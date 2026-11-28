#!/usr/bin/env node
// Offline adapter for the hash-pinned official Pixel Snapper web worker/WASM.
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import crypto from 'node:crypto';

const hashes = {
  worker: 'c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488',
  wasm: 'f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d',
};
function fail(message) { throw new Error(message); }
async function main() {
  const args = process.argv.slice(2);
  if (args.length === 0 || args.includes('--help')) {
    console.log('node run_pixel_snapper.mjs --worker FILE --wasm FILE --input PNG --output NEW.png [--colors 24] [--pixel-size N] [--palette HEX,HEX] [--report NEW.json]');
    return;
  }
  const options = { '--colors': '24' };
  const allowed = new Set(['--worker','--wasm','--input','--output','--colors','--pixel-size','--palette','--report']);
  for (let i=0; i<args.length; i+=2) {
    if (!allowed.has(args[i]) || !args[i+1] || args[i+1].startsWith('--')) fail(`Unknown/incomplete option: ${args[i]}`);
    options[args[i]] = args[i+1];
  }
  for (const flag of ['--worker','--wasm','--input','--output']) if (!options[flag]) fail(`Missing ${flag}`);
  const colors = Number(options['--colors']);
  if (!Number.isInteger(colors) || colors < 1 || colors > 256) fail('Colors must be an integer in 1..256');
  const size = options['--pixel-size'] === undefined ? null : Number(options['--pixel-size']);
  if (size !== null && (!Number.isFinite(size) || size < 1)) fail('Pixel size must be finite and >= 1');
  const palette = options['--palette'] ?? null;
  if (palette !== null && (!/^[a-f\d]{6}(,[a-f\d]{6})*$/i.test(palette) || palette.split(',').length > 256)) fail('Palette must contain 1..256 comma-separated six-digit hex values');
  const workerFile = path.resolve(options['--worker']);
  const wasmFile = path.resolve(options['--wasm']);
  const inputFile = path.resolve(options['--input']);
  const outputFile = path.resolve(options['--output']);
  const reportFile = options['--report'] ? path.resolve(options['--report']) : null;
  const inputs = new Set([workerFile,wasmFile,inputFile].map(s=>process.platform==='win32'?s.toLowerCase():s));
  for (const target of [outputFile,reportFile].filter(Boolean)) {
    const key = process.platform==='win32'?target.toLowerCase():target;
    if (inputs.has(key) || fs.existsSync(target)) fail(`Refusing to overwrite: ${target}`);
    if (!fs.existsSync(path.dirname(target))) fail(`Create output directory first: ${path.dirname(target)}`);
  }
  if (reportFile && outputFile.toLowerCase() === reportFile.toLowerCase()) fail('Output and report must be different files');
  const workerBytes = fs.readFileSync(workerFile);
  const wasmBytes = fs.readFileSync(wasmFile);
  const sha = bytes => crypto.createHash('sha256').update(bytes).digest('hex');
  if (sha(workerBytes)!==hashes.worker || sha(wasmBytes)!==hashes.wasm) fail('Official runtime hash mismatch; inspect the current official runtime or use the CLI');
  const input = fs.readFileSync(inputFile);
  const pngMagic = '89504e470d0a1a0a';
  if (input.subarray(0,8).toString('hex') !== pngMagic) fail('This adapter accepts PNG input');
  const worker = workerBytes.toString('utf8');
  const ending = /\}\)\(\);\s*$/;
  if (!ending.test(worker)) fail('Unexpected official worker wrapper');
  const sandbox = {
    TextDecoder,TextEncoder,Uint8Array,FinalizationRegistry,WebAssembly,console,
    self: {},
  };
  vm.createContext(sandbox);
  vm.runInContext(worker.replace(ending,';globalThis.pixelSnapperApi={init:h,processImage:x};})();'),sandbox,{filename:'verified-official-pixel-snapper-worker.js'});
  // Pass bytes directly; there is no fetch/network or browser analytics.
  sandbox.pixelSnapperModuleBytes = wasmBytes;
  await vm.runInContext('pixelSnapperApi.init({module_or_path:pixelSnapperModuleBytes})',sandbox);
  const output = Buffer.from(sandbox.pixelSnapperApi.processImage(new Uint8Array(input),colors,size,palette));
  if (output.subarray(0,8).toString('hex') !== pngMagic) fail('Processor did not return PNG');
  const report = {
    tool:'Sprite Fusion Pixel Snapper official WASM',input:inputFile,output:outputFile,
    colors_limit:colors,pixel_size_override:size,palette,
    width:output.readUInt32BE(16),height:output.readUInt32BE(20),
    worker_sha256:hashes.worker,wasm_sha256:hashes.wasm,
    alpha_postprocessing:'none; inspect output alpha separately',
  };
  fs.writeFileSync(outputFile,output,{flag:'wx'});
  if (reportFile) fs.writeFileSync(reportFile,JSON.stringify(report,null,2),{flag:'wx'});
  console.log(JSON.stringify(report));
}
main().catch(error=>{console.error(error.message);process.exitCode=1;});
