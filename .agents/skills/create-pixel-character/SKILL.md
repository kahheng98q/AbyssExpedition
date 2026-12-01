---
name: create-pixel-character
description: Create or refine pixel-art game characters in the bundled Neris style by default, maintain that style across chats, match explicit references, and clean pixels with Sprite Fusion Pixel Snapper. Deliver standalone previews first; animate and integrate only within the user's requested scope. Not for non-pixel illustrations or ChatGPT pets.
---

# Create and refine a pixel character

Match the requested visual result before treating technical grid checks as success. For a new concept, infer a fitting design from the available project; for a supplied reference, preserve its appearance instead of redesigning it.

## Persistent visual baseline

For this user's new characters and this game's roster, default to the **Neris Pixel Snapper style** saved in this skill, including in a fresh chat with no conversation history. Before designing or generating, read [references/neris-style.md](references/neris-style.md), view its bundled native image, and supply that image to the image-generation tool as a visual reference. Text such as "pixel art" or "dark fantasy" alone is insufficient. Resolve paths relative to this skill, not a previous chat's temporary directory.

Apply the baseline to proportions, pixel scale, outline weight, shading and palette structure; invent a distinct identity and equipment for a new character. A complaint image illustrates drift unless the user explicitly chooses it as the desired style. Explicit requests for a different style/project or exact-source cleanup take precedence; do not restyle an exact-source cleanup into Neris. If a required reference is unavailable, locate the installed copy or report the missing asset instead of inventing a match.

## Scope: artwork first, integration when requested

- For this user, an ambiguous character/art request defaults to independent artwork and a comparison preview. Do not write into the game, change its documentation, run a project import, or launch its save-bearing runtime during this stage. Use a separate work/output directory; project inspection may be read-only.
- An explicit request to create and integrate a playable character authorizes that complete workflow. Preview the actual art before applying it, and honor existing authorization without adding a redundant permission question solely because of this skill.
- If the user says to stop updating the game or rejects its appearance, suspend integration, including documentation/assets. Continue only the requested art work. Earlier integration permission does not override this restriction; resume game changes only after a clear later instruction.
- A standalone four-view image is a finished result for artwork-only work. It is not an animation sheet or verified playable character. For integration requests, continue through selection and actual play verification.

## Inspect before designing

When project context is relevant, use the path in the request or conversation. Read applicable `AGENTS.md`, specifications and art direction before any authorized project work. For image cleanup with a supplied reference, do not require a game project. Inspect relevant assets and determine only what the current scope needs:

- Engine/version, launch path, native viewport, tile and actor sizes, collision footprint, filtering, integer scaling and camera rounding.
- Existing proportions, silhouettes, palettes and lighting. View actual sprites and a real scene when available.
- Character/skill definitions, roster registration, selection and party UI, factory, movement, aiming, attack cadence, damage, health and animation state ownership.
- Acquisition, save schemas/migrations, promotions and companion rules where present; relevant tests, protected tools and required documentation.

For the user's **Abyss Expedition** project, read [references/abyss-expedition.md](references/abyss-expedition.md). Treat it as a source map and confirm current files; do not apply its dimensions or mechanics to other games.

Set a bounded acceptance contract. For artwork-only work, define visual fidelity and exported-file checks without writing game specifications. For authorized integration, use repository specifications where required and identify how the player selects/plays the character. Keep one-character scope; do not advance unrelated roadmap features.

## Choose a coherent concept

Choose an original name, role and concise world connection. Give the character one dominant shape and one or two equipment features that survive at native size and in grayscale. Use the active style reference's material ramps and light direction; add colors only where needed for separation.

Prefer existing combat capabilities configured through character data. Add a mechanic only if it materially serves the concept and fits the request. Avoid treating a recolor as a complete new character, or designing equipment that contradicts the actual attack.

## Produce game-ready art

Record the relevant art contract: source identity, native pixel size, directions, palette budget and transparency. For animation/integration, add anchors, frame layout, timing and render settings. Do not force every reference into a 32px canvas or change game dimensions to accommodate unapproved art.

- Keep a stable ground anchor, body proportions, equipment placement and light direction across poses. Use deliberate one-pixel clusters, crisp outlines and readable negative space.
- When animation is requested, include the game's states—typically idle, move, attack, hurt and death/downed—and directions. Fit anticipation, action and recovery to real attack timing; hold the final death pose where appropriate.
  - **8-direction top-down expansion:** Keep approved 4-view cardinal sprites (`S, E, N, W`) untouched and add only **`2` matching diagonal views** (`Front-Right 3/4 SE` and `Back-Right 3/4 NE`, horizontally mirrored to `SW`/`NW`) with subtle 3/4 top-down cues (visible crown/shoulder top plane, gently curved bottom hems, staggered boots on the same ground baseline). When snapping diagonal additions for an existing hero, lock Pixel Snapper with `--palette <hero-cardinal-hex>` so diagonal views share 100% of the approved cardinal palette (`0` outside-palette colors).
  - **Articulated color-block pixel rig baking:** Prefer a deterministic segmented rig (`tools/pixel_rig_animator.gd` in Abyss Expedition) over naive `1–2px` cutout shifting: keep head/face and central torso cohesive (never vertically slicing faces or chests), isolate detached/off-side staffs or weapons from boots, duplicate intact side-view boots into opposing full-width stride legs, animate 6-frame Contact/Down/Passing gait with torso lean, head lag, cloak drag, and palette-locked seam bridging while keeping `idle0` 100% pixel-identical and binary-alpha pure. Visually inspect **Color-Block Sketch vs. Final 2× walk strips** before shipping to catch joint slits or staff-to-boot overlaps.
- **Default generation workflow (Prompt-First / Manual User Generation):** For new artwork, do **not** call built-in `image-generator` or launch browser automation by default. Instead, inspect the project and `neris-style-native.png`, finalize the concept(s), and deliver **ready-to-copy generation prompt(s)** directly to the user (plus a saved prompt sheet in the scratch folder for multi-sprite batches) alongside a clickable path to `references/images/neris-style-native.png` (and the existing hero source PNG when adding diagonal/promotion views). Bake these rules into every prompt: flat solid pure white (`#FFFFFF`) background, generous whitespace between views, consistent ground baseline, no ground shadow/text/grid lines, `2 side views (Right/Left)` for regular/elite enemies, `4 views (Front/Right/Back/Left)` for new heroes/bosses, or `2 diagonal views (SE Front-Right 3/4 / NE Back-Right 3/4)` for 8-direction hero upgrades, crisp `1–2px` dark navy outer outlines enclosing the silhouette, `2–3` flat tones per material, upper-left lighting, and semantic color lock (avoid bright warning-orange/red). Once the user uploads the generated image(s), proceed immediately to exterior flood-fill background removal, official **Sprite Fusion Pixel Snapper** cleanup, binary alpha normalization, and `1× / 2×` Neris scale-lineup (plus 8-dir turnaround + walk-strip preview when animating). Only use automated generation backends (connected MCP, [scripts/generate_nano_banana.mjs](scripts/generate_nano_banana.mjs), or probe-first built-in `image-generator` per [references/image-backends.md](references/image-backends.md)) when the user **explicitly requests automated generation**. For cleanup of an existing reference, use that exact image as the starting input; do not silently regenerate it. A procedural/code-native replacement is appropriate only when it preserves the requested appearance or the user asked for it. A simpler silhouette that passes pixel tests is not an adequate substitute for the approved design.
- Use **Sprite Fusion Pixel Snapper** as the preferred cleanup step for AI-generated/off-grid character artwork. Read [references/pixel-snapper.md](references/pixel-snapper.md) for tool setup, palette/grid comparisons, palette-locked `--palette` cleanup, alpha handling and exact-source provenance. If the user names Pixel Snapper, actually run its CLI or official WASM; do not substitute plain resizing/quantization or claim another method is that tool. Already-clean native assets need no destructive cleanup.
- Inspect at native size and integer zoom. For the default style, compare the result beside the bundled Neris at the same native pixel scale using the visual checks in `references/neris-style.md`. Fix proportion or rendering drift before treating cleanup as finished. Preserve the reference's proportions, facial features, clothing material ramps, silhouette and equipment arrangement. Distinguish concept, processed artwork, formatted animation assets and real engine screenshots.
- Keep editable source or a reproducible baker with production assets. Import with nearest sampling, lossless settings and no unintended mipmaps. Apply integer presentation and UI portrait scaling without rounding physics positions.

For **Godot 4** atlases, the read-only helper [scripts/validate_pixel_sheet.gd](scripts/validate_pixel_sheet.gd) checks dimensions, frame occupancy, palette size and alpha against explicit flags. Use the project's pinned engine against an isolated workspace; do not point artwork-only validation at the game directory. Example:

```text
<godot> --headless --audio-driver Dummy --path <isolated-project> --script <absolute-skill-path>/scripts/validate_pixel_sheet.gd -- --sheet <absolute-sheet.png> --cell-width 96 --cell-height 96 --columns 22 --rows 8 --max-colors 24
```

Supply the current character's contract (e.g., `96×96` or `112×112` cells, `--rows 4` for 4-dir or `--rows 8` for 8-dir hero atlases, `--max-colors 24`). The helper cannot prove consistent anatomy, readable silhouettes or attractive animation; inspect those visually at 1× and integer zoom.

## Integrate without moving game rules into presentation

Apply this section only when integration is currently authorized.

Register the character, abilities and assets through data-driven interfaces. Preserve existing character paths. Where needed, add an optional character-specific visual resource rather than replacing every profession's presentation.

Drive sprite state from authoritative gameplay state. Respect existing priority; commonly death > hurt > attack > move > idle. Use the active simulation clock so pause, focus loss and speed modes behave consistently. Select authored directional views or quantize artwork direction (for 8-direction atlases, preserve backward-compatible row order `0=S, 1=E, 2=N, 3=W, 4=SE, 5=NE, 6=NW, 7=SW`, allow per-sheet `4`/`8`-dir detection, apply `±6°` angular hysteresis to stop boundary flicker, and use brief strike-turn blending during move-while-attacking so kiting stays fluid); avoid arbitrary sprite rotation that distorts its grid. Keep hitboxes, damage, cooldowns and RNG out of rendering code.

Check the complete path: catalog → ownership/acquisition → selection → party snapshot → factory → gameplay → promotion/companion → results/restart. Preserve identity after promotion while retaining the branch's real mechanics and readable cues. Make the character reachable through normal play; a debug-only spawn is insufficient.

If existing profiles need access, use the game's transaction/migration system for an additive entitlement. Preserve currency, selection, companions, seed, history, pending reveals, random state and prior receipt evidence. Make retries idempotent and preserve failed-save blocking. Do not reinterpret historical schema requirements or reset a profile. Test disposable profiles, never the player's live save.

Account for the additional roster slot in UI bounds, scroll/focus navigation and count assumptions. Update legitimate fixture-size expectations while preserving reward and probability assertions. Reproduce suspected unrelated failures on an unmodified baseline; do not weaken assertions to make a report green.

## Verify and finish

For artwork-only work, verify the actual exported PNGs (dimensions, opaque color count, alpha, visible details) and deliver native PNGs plus a labeled nearest-neighbor preview. Record source file, tool/settings and any alpha cleanup. Do not write game docs or claim runtime verification.

For authorized integration, use the project's validation entry points and protected-feature checks. Meaningful coverage normally includes:

- Import/parsing and resource wiring; palette, alpha, cell layout and animation frame bounds.
- Normal selection/launch, real movement, committed attacks and actual damage, hurt/death, pause/focus, companions and promotion branches.
- Save/reopen and legacy access, including failed-write retry and pending collection history when affected; deterministic behavior where promised.
- Actual engine rendering: inspect native-size appearance on the real background, every direction/state, owner cues, promotion/companion identity and portrait/menu layout. Exercise normal input; direct state mutation may stage a scene but does not prove controls work.

Keep screenshots as actual runtime captures. Preserve logs and accurately report failures, blocked checks and omitted exports/human/performance acceptance. If using an isolated copy, verify originals are unchanged before applying the patch, retain appropriate backups, compare installed files, then smoke-test the actual project path. Do not leave the implementation only in scratch space.

For authorized game changes only, update repository-required documentation, provenance and task evidence in the same task. Preserve dashboard structure; add real character art and screenshots with working offline links. Do not reuse Neris's historical test counts as new verification claims.

Finish concisely in the user's language. For artwork, show the processed result, link native files and state that the game was unchanged when relevant. For integration, include playable behavior, launch/selection path, actual verification and material limits. Do not mistake test counts for the user's visual acceptance.
