# Pixel Snapper: preserve the artwork, repair the pixels

Use for off-grid/AI-generated character images and whenever the user explicitly requests this tool. Start from the user's actual file, preserving it unchanged. A previously generated high-resolution source may be processed separately; label its different provenance rather than calling it the uploaded reference. Do not regenerate or replace the character to simplify cleanup.

Official source: https://github.com/Hugo-Dz/spritefusion-pixel-snapper

## Run the actual tool

Prefer an installed free CLI (`spritefusion-pixel-snapper --help`). Its documented interface is:

```text
spritefusion-pixel-snapper input.png output.png 24
spritefusion-pixel-snapper input.png output.png 32 --pixel-size 3
spritefusion-pixel-snapper input.png output.png --palette "101425,204956,f0e8c7"
```

Use unique output paths. If Cargo is available, the official repo supports `cargo install spritefusion-pixel-snapper` or building its source. Avoid installing a large global toolchain solely for a small image cleanup when the official WASM can run locally. Downloading the free source/runtime does not require buying the Desktop Edition. Use only official repository/site components and available network permissions.

### Node/WASM fallback without Rust

The helper [../scripts/run_pixel_snapper.mjs](../scripts/run_pixel_snapper.mjs) runs the official web processor locally with Node's built-in modules. It accepts the verified worker/WASM snapshot used successfully on 2026-11-27; no binary is bundled or downloaded automatically.

The known pair is:

- Worker: `https://www.spritefusion.com/_app/immutable/workers/worker-CVhXJnTr.js`
- WASM: `https://www.spritefusion.com/_app/immutable/workers/assets/spritefusion_pixel_snapper_bg-DfSbmZKz.wasm`
- Worker SHA256: `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`
- WASM SHA256: `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`

Reuse verified cached copies when available; otherwise download into a task-local tool directory. These are a pinned, working snapshot, not a guarantee that the live website keeps the same asset names. If unavailable or hashes differ, inspect the current official module or use the CLI; do not bypass the helper's hash check or claim a different binary was tested.

```text
node <skill>/scripts/run_pixel_snapper.mjs --worker <official-worker.js> --wasm <official.wasm> --input <source.png> --output <new-output.png> --colors 24
```

Optional `--pixel-size 3`, `--palette HEX,HEX`, `--report new-report.json`. The helper makes no network requests and refuses overwriting existing outputs. It exposes the downloaded worker's existing init/processing function; its WASM algorithm is unchanged.

Pixel snapping does not establish style consistency. For new characters in this user's default style, first follow [neris-style.md](neris-style.md); correct anatomy/proportion/shading drift before snapping. Exact-source cleanup must still preserve the source design.

## Compare without changing the design

For a new cleanup, compare a small set of appropriate options. 24- and 32-color limits are useful starting comparisons for a multi-material fantasy sprite; respect an explicit palette instead of forcing these values. If auto detection merges facial/armor details, try a pixel-size override informed by the source's visible grid. An override guides the tool's cuts; it does not guarantee an exact requested width/height.

Show the original and processed result, with nearest-neighbor integer zoom of native outputs. Check face/eyes, outline corners, shoulder armor, cloak folds, bow curve and lantern; color count or grid alignment alone cannot establish artistic quality. Label the *setting* separately from measured opaque colors: the bundled final Neris PNG uses 22 opaque RGB colors with a 24-color setting. Measure the final decoded PNG instead of inferring its count from the setting.

Do not force a cleaned turnaround into 32×32 or 32×48, stretch it to match old game cells, or describe a four-view strip as an animation atlas. Uniform frame layout/animation is a later task when requested.

## Transparency and delivery

- **Exterior white-background pre-pass (for pure-white `#FFFFFF` AI outputs):** Remove the white backdrop via BFS flood-fill starting strictly from image borders (with a small bright/low-saturation halo trim limited to pixels touching exterior transparency). Never apply global white-color keying, which eats ivory highlights inside weapons, eyes, or bone armor.
- **Palette-locked expansion (`--palette HEX,HEX`):** When snapping new diagonal (`SE + NE`) or variant views for an existing approved character, extract the exact opaque RGB hex list from that character's approved cardinal source PNG and pass it via `--palette` to `run_pixel_snapper.mjs`. This keeps the snapped output 100% inside the approved palette (`0` outside-palette colors) and prevents hue shifts between cardinal and diagonal rows.

Inspect exported alpha, not only RGB. Pixel Snapper may retain the input's partial alpha; it is not guaranteed to make binary edges. For solid sprites intended to have binary transparency, a documented post-pass can map alpha below a chosen threshold to 0 and the rest to 255 **without changing RGB or pixel positions**. Keep the raw tool output. Do not threshold intentional shadows/translucency automatically.

A screenshot's checkerboard can be baked RGB content, not transparency. Preserve it in the exact-reference processing result and disclose it; a separate truly transparent source is a different input. Do not silently erase dark clothing using a background-color rule.

Deliver native transparent PNGs where available, a labeled comparison preview and the chosen settings. Measure dimensions, visible opaque RGB colors and partial-alpha pixels on the final files. Record tool provenance/hash, actual input file and post-processing. Keep everything outside the game until integration is requested; do not invoke game imports or alter its dashboard to document an art-only preview.
