# Image Generation Workflow, Prompt-First Default & Optional Backends

## Default Workflow: Prompt-First (Manual User Generation)

By default for this user, **do not invoke built-in `image-generator` or browser automation** when creating new sprites. Instead:

1. Inspect the project requirements and [neris-style-native.png](images/neris-style-native.png).
2. Output **clean, ready-to-copy generation prompt(s)** directly in chat (and save a `.md` prompt sheet in the scratch folder when generating 2+ sprites).
3. Include a clickable link to `references/images/neris-style-native.png` so the user can attach it once in **Google Nano Banana / Gemini** (or ChatGPT Image / PixelLab).
4. Bake clean-extraction requirements into every prompt:
   - Completely flat, solid pure white (`#FFFFFF`) background with generous whitespace between views.
   - Same ground baseline across views; **no ground shadow, no text, no labels, no grid lines**.
   - Layout: **4 views (`Front / Right / Back / Left`)** for playable heroes & bosses; **2 side views (`Left sprite facing RIGHT, Right sprite facing LEFT`)** for regular/elite enemies (unless 4 views are requested).
   - Style lock: Neris compact stylized proportions, crisp `1–2px` dark navy/near-black outer outlines completely enclosing the silhouette, `2–3` broad flat tones per material, upper-left lighting, `16–24` colors (`24–32` for bosses), and semantic color lock (avoid bright warning-orange `#ffc240` / neon red on ordinary enemies/clothing).
5. Wait for the user to upload the generated image(s), then immediately run outer white flood-fill transparency removal, official **Sprite Fusion Pixel Snapper** (`run_pixel_snapper.mjs`), binary alpha normalization (`threshold 128`), and `1× / 2×` Neris scale-lineup preview.

---

## Optional Automated Backends (Only When Explicitly Requested)

If the user explicitly asks the agent to generate images automatically, select the highest-priority available backend below, then run [pixel-snapper.md](pixel-snapper.md) on off-grid outputs:

1. **Connected Image / Pixel-Art MCP Server (Preferred when installed)**
   - **PixelLab MCP** (native grid-aligned transparent pixel art + multi-direction rotations + style reference support; may not need Pixel Snapper cleanup if already grid-clean).
   - **Nano Banana / Gemini Image MCP** (calls Gemini Nano Banana models via `GEMINI_API_KEY`, writes images directly to disk, supports reference images and parallel tool calls).
2. **Direct Gemini Nano Banana 2.1 API Script (`scripts/generate_nano_banana.mjs`) or `gemini-api` CLI**
   - Uses `GEMINI_API_KEY` from Google AI Studio (`https://aistudio.google.com`) with **zero npm dependencies** (Node 18+ built-in `fetch`).
   - Supports attaching `neris-style-native.png` directly and running **parallel batch manifests** (`--manifest jobs.json --concurrency 3`) to generate all sprites in one command instead of 1-by-1 browser clicking.
3. **Built-in `image-generator` Subagent (Probe-First for Batches)**
   - Fine for 1–2 standalone sprites when capacity is available.
   - **Mandatory Batch Rule (3+ sprites):** Probe **1 sprite first** before fanning out parallel subagents. If it returns `HTTP 429 RESOURCE_EXHAUSTED`, stop immediately and switch to Backend 1 or 2 (or ask the user) instead of burning N parallel failed calls.
   - Note that built-in `image-generator` writes to its own artifact directory and cannot copy files to arbitrary scratch paths; copy its returned file path into the working directory afterward.
4. **Browser Web UI Fallback (Last Resort Only)**
   - Consumer subscriptions (e.g., Google AI Plus on `gemini.google.com`) are **separate** from Google AI Studio API keys (`GEMINI_API_KEY`) and from Antigravity's built-in image quota.
   - Browser automation on `gemini.google.com` is fragile and slow (Google sign-in guard, blocked automated file uploads on auth-framed pages, and browser download path limitations requiring Lightbox screenshot cropping). Use only when the user explicitly requests it and no API/MCP backend is configured.

---

## Option A: Connect Nano Banana (Gemini Image) via MCP

Add a Nano Banana MCP server to Antigravity's global MCP config at **`~/.gemini/config/mcp_config.json`** (Windows: `C:\Users\<user>\.gemini\config\mcp_config.json`):

```json
{
  "mcpServers": {
    "nano-banana": {
      "command": "npx",
      "args": ["-y", "@jimothy-snicket/gemini-image-mcp"],
      "env": {
        "GEMINI_API_KEY": "YOUR_GOOGLE_AI_STUDIO_API_KEY"
      }
    }
  }
}
```

Alternative Nano Banana MCP servers (same `GEMINI_API_KEY` pattern):
- `@lyalindotcom/nano-banana-mcp` (includes Sharp crop/resize/grid stitching helpers)
- `chrischall/gemini-mcp` (Gemini v1beta Nano Banana / Nano Banana Pro)

> **Important:** Do **not** configure unofficial browser-cookie scraping MCPs (e.g., `gemini-webapi-mcp`); they bypass normal auth boundaries and break on session rotation.

---

## Option B: Connect PixelLab Remote HTTP MCP (Native Pixel Art)

PixelLab provides an official hosted Streamable HTTP MCP server (`https://api.pixellab.ai/mcp`) that generates true grid-aligned transparent pixel sprites and multi-direction turnarounds with style references. Add it to `~/.gemini/config/mcp_config.json`:

```json
{
  "mcpServers": {
    "pixellab": {
      "url": "https://api.pixellab.ai/mcp",
      "headers": {
        "Authorization": "Bearer YOUR_PIXELLAB_API_TOKEN"
      }
    }
  }
}
```

Inspect active servers in Antigravity via **Additional Options (...) → MCP Servers**.

---

## Option C: Zero-Dependency Batch Generator (`scripts/generate_nano_banana.mjs`)

If `GEMINI_API_KEY` is set in the environment (no MCP restart or npm install required), run the bundled script directly against the official **Gemini Interactions REST API** (`gemini-nano-banana-2.1` default; also supports `gemini-3-pro-image` and `gemini-3.1-flash-image`):

### Single sprite
```powershell
$env:GEMINI_API_KEY = "YOUR_KEY"
node .agents/skills/create-pixel-character/scripts/generate_nano_banana.mjs `
  --prompt "Create a crisp 2-view pixel-art sprite sheet..." `
  --ref .agents/skills/create-pixel-character/references/images/neris-style-native.png `
  --output scratch/preview/raw/thrall_raw.png
```

### Parallel batch manifest (recommended for 3+ sprites)
Create a JSON file (`jobs.json`):
```json
{
  "model": "gemini-nano-banana-2.1",
  "default_refs": [
    ".agents/skills/create-pixel-character/references/images/neris-style-native.png"
  ],
  "jobs": [
    { "id": "broodling", "prompt": "...", "output": "raw/broodling_raw.png" },
    { "id": "brinejaw", "prompt": "...", "output": "raw/brinejaw_raw.png" }
  ]
}
```
Run with bounded concurrency (default `3`, with automatic retry/backoff on transient 429/503):
```powershell
node .agents/skills/create-pixel-character/scripts/generate_nano_banana.mjs `
  --manifest scratch/preview/jobs.json `
  --concurrency 3 `
  --report scratch/preview/generation-report.json
```

> **Billing note:** Google AI Studio (`GEMINI_API_KEY`) is billed/metered separately from consumer **Google AI Plus** subscriptions on `gemini.google.com`.

---

## Option D: Open-Source GitHub Generators & Hardware Reality Check

- **ComfyUI + `brunocpf/spritekiln`** (40+ nodes / ~30 workflows for 2D pixel sprites, multi-angle rotations, animation sheets, tilesets) or **`Tidwell32/comfyui-sprite-generator`** (character image + pose skeleton → animation frames) or **`alanfrigo/pixel-studio`** / **`zeikar/dotomata`**.
- **Hugging Face SD 1.5 sprite checkpoint**: `Onodofthenorth/SD_PixelArt_SpriteSheet_Generator` (4-view tags `PixelartFSS/RSS/BSS/LSS`; lighter than SDXL/Flux).
- **Important GPU VRAM note**: Modern open-weight image-edit/SDXL/Flux/Qwen workflows (e.g., SpriteKiln with SDXL/Flux) typically require **8–12+ GB VRAM** for comfortable speed. On a **4 GB VRAM GPU (such as GTX 1650)**, only older SD 1.5 checkpoints run locally (with much weaker style-matching to `neris-style-native.png` than Nano Banana 2.1 or PixelLab).
- **Why another `SKILL.md` alone does not fix quota**: Skills (such as `pixel-art-sprites` or `agent-sprite-forge`) are prompt/script instructions — they still require an underlying image backend (MCP server, `GEMINI_API_KEY`, or local GPU model). Upgrading this skill with `generate_nano_banana.mjs` + MCP config directly solves the missing backend problem while keeping your exact **Neris Pixel Snapper** pipeline intact.
