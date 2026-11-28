---
trigger: always_on
description: Mandatory pixel-art style, entity scale hierarchy, semantic color rules, promotion sheets, UI portraits, and Pixel Snapper workflow for Abyss Expedition.
---

# Abyss Expedition — Mandatory Art Rules

Canonical specification: `docs/art-direction.md`. Character workflow skill: `.agents/skills/create-pixel-character/SKILL.md`.
Apply these rules automatically whenever creating, editing, reviewing, or integrating sprites, enemies, bosses, environments, VFX, or UI art in this project.

## 1. Viewport, Sampling & Grid Law
- **Logical viewport**: `640×360` with integer keep-aspect window stretch (`1280×720` at 2×) and `TEXTURE_FILTER_NEAREST` (lossless PNG, no mipmaps).
- **1:1 native texel density**: 1 source sprite pixel = 1 logical world pixel. Never fractionally scale or arbitrarily rotate pixel-art sprites at runtime.
- **Physics vs. presentation**: Keep continuous physics and decoupled gameplay collision radii; round only visual drawing and camera coordinates. Presentation never owns damage, cooldowns, hitboxes, or gameplay RNG.

## 2. World & Entity Scale Hierarchy
- **Playable Heroes**: `~80–85px` visible body height inside `96×96` transparent cells (preserving `+14px` ground/foot anchor).
- **Swarm / Small Enemies** (e.g., Broodling, Brinejaw): `28–40px` body height (`48×48` or `64×64` cells).
- **Standard / Humanoid Enemies** (e.g., Thrall, Cantor, Husk): `52–68px` body height (`80×80` or `96×96` cells — slightly more compact/hunched so `80–85px` heroes stand clearly above dense hordes).
- **Elite / Large Enemies** (e.g., Reef Broodmother): `76–92px` body height (`96×96` or `112×112` cells).
- **Bosses** (e.g., Tidebound Hierophant): `112–136px` body height (`144×144` or `160×160` cells, visibly towering over heroes).
- **World Terrain**: `16×16` grid foundation; walkable decals/shelves must never masquerade as blocking obstacles.

## 3. Unified Neris Pixel Snapper Visual Style
- **Style authority**: `.agents/skills/create-pixel-character/references/images/neris-style-native.png` (`278×94`, SHA256 `d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05`). Supply this file as a visual reference whenever generating new sprites.
- **Proportions & Shading**: Compact stylized proportions (prominent head/headgear, short sturdy limbs, broad readable torso — never tall slender realistic/anime anatomy). `1–2px` dark navy/near-black outer outlines, `2–3` flat tones per material, consistent upper-left light source, minimal readable facial/hair clusters.
- **Pixel Purity**: Binary alpha (`0` or `255`) on solid sprites; zero fuzzy anti-aliasing, zero airbrushed gradients, zero mixed pixel sizes ("mixels").
- **Palette Targets**: `~16–24` opaque colors (`24`-color Pixel Snapper setting default) for heroes and regular enemies; up to `32` colors for bosses.
- **Terrain Contrast**: Backgrounds and terrain use desaturated coastal slate/stone/brine tones with `0–1px` muted outlines so dark-outlined actors pop cleanly.

## 4. Animation & Branching Promotion Rules
- **State priority**: `death > hurt > attack > move > idle`, driven strictly by the active simulation clock.
- **Heroes (Two-Stage Standard)**: `4 directions (S, E, N, W) × 22 columns` (`idle 4 @ 6fps`, `move 6 @ 10fps`, `attack 4 / 12 active ticks`, `hurt 2 / 8 active ticks`, `death 6 @ 8fps hold last`). Stage 1 baseline uses a deterministic integer-cutout baker (`tools/bake_*_art.gd`) from an approved 4-view turnaround with `idle0` 100% pixel-identical to the source; upgradeable later to Stage 2 true keyframe poses.
- **Enemies & Bosses**: `2-direction` (left/right) sheets for regular/elite enemies and `4-direction` sheets for bosses, covering `idle/move`, `windup/attack`, `hurt`, and `death`.
- **Promotions (Aren Model)**: Preserve the hero's face, hair, and core identity while supplying `VisualSet.profession_sprite_sheets` with distinct **weapon/equipment silhouettes** readable even in grayscale. Tiny procedural accent dots are temporary fallbacks only.

## 5. Faction Palettes, Semantic Color Lock & Comfort
- **Strictly Reserved Gameplay Colors** (never dilute on ordinary clothing or decorative terrain):
  - **Bright Orange -> Red**: Enemy attack telegraphs and hazard impacts ONLY.
  - **Bright Cyan**: XP gems / pickups and UI info ONLY.
  - **Mint / Seafoam Green**: Healing (`+X.X`) and Rescue Zone safe boundary ONLY.
  - **Ownership & Hurt**: Pale gold (`#f3dc9e`) overhead arrow + mint-teal (`#a9e8d2`) foot ring for active leader; muted slate-teal (`#8aa9b1`) foot ring for companions; coral for player hurt numbers.
- **Faction Separation**: Guild heroes wear grounded fantasy materials (warm ivory/bone, leather, steel, muted teal/indigo/crimson/ochre cloth; Abyss promotions restrict violet to weapons, runes, or trim — never full corrupted-enemy purple bodies). Abyss enemies use drowned chitin/kelp/bone with high-chroma violet crests/rings reserved for Corruption.
- **Visual Comfort**: Never add full-screen flashes, camera shake, or hitstop/time-scale distortion.

## 6. UI Portraits & Surfaces
- **Standard Card Portrait**: `32×32` integer head/upper-body crop from the approved front sprite (`idle0`), scaled at integer nearest-neighbor (`1×` in `40px` Guild cards, `2×` in `72px` detail panels). Optional dedicated `64×64` Pixel Snapper bust portraits are allowed later for major inspect/summon views.
- **UI Aesthetic**: Dark-slate surfaces (`#14232e` / `#263c40`), aged gold (`Style.GOLD`) primary selection borders, coastal teal (`Style.TEAL`) info accents, compact minimal text, integer scaling.

## 7. Workflow Gate, Provenance & Legacy Assets
- **Preview-First Gate**: Unless the user explicitly requests full game integration upfront, deliver standalone native PNGs + integer-zoom comparisons side-by-side with Neris in a scratch/output folder first — do **not** write into game folders, run imports, touch saves, or edit game docs during art preview.
- **Provenance & Reproducibility**: Every integrated sprite asset requires retaining the untouched approved Pixel Snapper PNG + SHA256 check + deterministic baker script (`tools/bake_*_art.gd`) + `assets/provenance.md` entry. Always run real **Sprite Fusion Pixel Snapper** (CLI or verified official WASM) + documented binary alpha pass (`threshold 128` preserving RGB/positions) when cleaning generated/off-grid art.
- **Incremental Legacy Policy**: Existing procedural placeholders (remaining 5 heroes, current baked procedural enemies/coast/VFX) remain valid fallbacks until replaced one-by-one on explicit request. Never silently bulk-replace legacy assets, and never introduce new assets that violate the canonical Neris standard.
