#!/usr/bin/env node
// Zero-dependency Gemini Nano Banana (Interactions REST API) sprite generator.
// Supports single-image generation and bounded-concurrency batch manifests with style reference PNGs.
import fs from 'node:fs';
import path from 'node:path';

const API_URL = 'https://generativelanguage.googleapis.com/v1beta/interactions';
const API_REVISION = '2026-05-20';
const DEFAULT_MODEL = 'gemini-nano-banana-2.1';

function fail(message) {
  throw new Error(message);
}

function mimeFor(filePath) {
  const ext = path.extname(filePath).toLowerCase();
  if (ext === '.png') return 'image/png';
  if (ext === '.jpg' || ext === '.jpeg') return 'image/jpeg';
  if (ext === '.webp') return 'image/webp';
  fail(`Unsupported reference image extension: ${filePath}`);
}

function extractImageBlock(payload) {
  if (payload?.output_image?.data) return payload.output_image;
  const containers = [payload?.outputs, payload?.steps, payload?.interaction?.outputs];
  for (const list of containers) {
    if (!Array.isArray(list)) continue;
    for (let i = list.length - 1; i >= 0; i -= 1) {
      const item = list[i];
      if (item?.type === 'image' && item?.data) return item;
      const nested = item?.content ?? item?.parts ?? item?.model_output;
      if (Array.isArray(nested)) {
        for (let j = nested.length - 1; j >= 0; j -= 1) {
          if (nested[j]?.type === 'image' && nested[j]?.data) return nested[j];
        }
      }
    }
  }
  return null;
}

async function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

async function generateOne({ id, prompt, refs, output, model, apiKey, retries = 2 }) {
  const outPath = path.resolve(output);
  if (fs.existsSync(outPath)) fail(`Refusing to overwrite existing output: ${outPath}`);
  fs.mkdirSync(path.dirname(outPath), { recursive: true });

  const input = [{ type: 'text', text: prompt }];
  const resolvedRefs = [];
  for (const ref of refs) {
    const absRef = path.resolve(ref);
    if (!fs.existsSync(absRef)) fail(`Missing reference image: ${absRef}`);
    resolvedRefs.push(absRef);
    input.push({
      type: 'image',
      mime_type: mimeFor(absRef),
      data: fs.readFileSync(absRef).toString('base64'),
    });
  }

  let lastError = null;
  for (let attempt = 0; attempt <= retries; attempt += 1) {
    const res = await fetch(API_URL, {
      method: 'POST',
      headers: {
        'x-goog-api-key': apiKey,
        'Content-Type': 'application/json',
        'Api-Revision': API_REVISION,
      },
      body: JSON.stringify({ model, input }),
    });
    if (res.ok) {
      const data = await res.json();
      const img = extractImageBlock(data);
      if (!img?.data) {
        fail(`No image output returned for ${id || outPath}: ${JSON.stringify(data).slice(0, 400)}`);
      }
      const bytes = Buffer.from(img.data, 'base64');
      fs.writeFileSync(outPath, bytes, { flag: 'wx' });
      return {
        id: id || path.basename(outPath),
        model,
        refs: resolvedRefs,
        output: outPath,
        mime_type: img.mime_type || 'image/png',
        size_bytes: bytes.length,
        interaction_id: data?.id || null,
      };
    }
    const text = await res.text();
    lastError = new Error(`HTTP ${res.status} for ${id || outPath}: ${text.slice(0, 400)}`);
    if ((res.status === 429 || res.status >= 500) && attempt < retries) {
      await sleep((attempt + 1) * 3000);
      continue;
    }
    throw lastError;
  }
  throw lastError;
}

function parseArgs(argv) {
  const opts = { refs: [], model: DEFAULT_MODEL, concurrency: 3 };
  for (let i = 0; i < argv.length; i += 1) {
    const flag = argv[i];
    if (flag === '--help' || flag === '-h') return { help: true };
    if (flag === '--dry-run') { opts.dryRun = true; continue; }
    const val = argv[i + 1];
    if (!val || val.startsWith('--')) fail(`Missing value for ${flag}`);
    i += 1;
    if (flag === '--prompt') opts.prompt = val;
    else if (flag === '--prompt-file') opts.prompt = fs.readFileSync(path.resolve(val), 'utf8').trim();
    else if (flag === '--ref') opts.refs.push(val);
    else if (flag === '--output') opts.output = val;
    else if (flag === '--model') opts.model = val;
    else if (flag === '--manifest') opts.manifest = val;
    else if (flag === '--concurrency') opts.concurrency = Math.max(1, Math.min(6, Number(val) || 3));
    else if (flag === '--report') opts.report = val;
    else fail(`Unknown option: ${flag}`);
  }
  return opts;
}

async function runPool(jobs, concurrency, worker) {
  const results = new Array(jobs.length);
  let next = 0;
  async function lane() {
    while (next < jobs.length) {
      const idx = next;
      next += 1;
      results[idx] = await worker(jobs[idx], idx);
    }
  }
  await Promise.all(Array.from({ length: Math.min(concurrency, jobs.length) }, () => lane()));
  return results;
}

async function main() {
  const opts = parseArgs(process.argv.slice(2));
  if (opts.help || (!opts.manifest && (!opts.prompt || !opts.output))) {
    console.log([
      'Usage:',
      '  Single: node generate_nano_banana.mjs --prompt "..." --ref neris.png --output out.png [--model gemini-nano-banana-2.1] [--dry-run]',
      '  Batch:  node generate_nano_banana.mjs --manifest jobs.json [--concurrency 3] [--report report.json] [--dry-run]',
      'Requires GEMINI_API_KEY in environment (unless --dry-run).',
    ].join('\n'));
    return;
  }

  let jobs = [];
  if (opts.manifest) {
    const manifestPath = path.resolve(opts.manifest);
    const manifestDir = path.dirname(manifestPath);
    const cfg = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
    const defaultModel = cfg.model || opts.model || DEFAULT_MODEL;
    const defaultRefs = (cfg.default_refs || []).map(r => path.resolve(manifestDir, r));
    if (!Array.isArray(cfg.jobs) || cfg.jobs.length === 0) fail('Manifest must contain a non-empty jobs array');
    jobs = cfg.jobs.map(j => ({
      id: j.id || path.basename(j.output || 'sprite'),
      prompt: j.prompt,
      refs: j.refs ? j.refs.map(r => path.resolve(manifestDir, r)) : [...defaultRefs, ...opts.refs],
      output: path.resolve(manifestDir, j.output),
      model: j.model || defaultModel,
    }));
  } else {
    jobs = [{
      id: path.basename(opts.output),
      prompt: opts.prompt,
      refs: opts.refs,
      output: path.resolve(opts.output),
      model: opts.model,
    }];
  }

  if (opts.dryRun) {
    const preview = jobs.map(j => ({
      id: j.id,
      model: j.model,
      refs: j.refs.map(r => ({ path: path.resolve(r), exists: fs.existsSync(path.resolve(r)) })),
      output: j.output,
      prompt_chars: j.prompt.length,
    }));
    console.log(JSON.stringify({ dry_run: true, api_url: API_URL, api_revision: API_REVISION, count: jobs.length, jobs: preview }, null, 2));
    return;
  }

  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) fail('GEMINI_API_KEY environment variable is not set. Create a key at https://aistudio.google.com or configure a Nano Banana / PixelLab MCP server.');

  const results = await runPool(jobs, opts.concurrency, async job => {
    const res = await generateOne({ ...job, apiKey });
    console.error(`GENERATED ${res.id} -> ${res.output} (${res.size_bytes} bytes)`);
    return res;
  });

  const summary = { tool: 'Gemini Nano Banana Interactions REST API', api_revision: API_REVISION, count: results.length, results };
  if (opts.report) {
    const repPath = path.resolve(opts.report);
    if (fs.existsSync(repPath)) fail(`Refusing to overwrite existing report: ${repPath}`);
    fs.mkdirSync(path.dirname(repPath), { recursive: true });
    fs.writeFileSync(repPath, JSON.stringify(summary, null, 2), { flag: 'wx' });
  }
  console.log(JSON.stringify(summary, null, 2));
}

main().catch(err => {
  console.error(err.message);
  process.exitCode = 1;
});
