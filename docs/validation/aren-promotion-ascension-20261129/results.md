# Aren Promoted Avatars & Fire-Emblem Ascension Reveal — Validation Results (2026-11-29)

- **Engine**: Pinned Godot `4.5.stable.official.876b29033` (`tools/godot-4.5/Godot_v4.5-stable_win64_console.exe`)
- **Profile Isolation**: `APPDATA` isolated to `tools/runtime-appdata`; tests use unique `user://tests/*` roots; live player saves untouched.
- **Pixel Snapper Provenance**: Official Sprite Fusion Pixel Snapper WASM (`worker` SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, `wasm` SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`), `--colors 24 --pixel-size 4`, binary alpha `threshold 128` (`0` partial-alpha pixels).
  - `assets/actors/aren-swordmaster-pixelsnapper-source.png` (`251×88`, `24` opaque colors) — SHA256 `eb74d7b03211c7ed85c7e7115b75cb1df0515c8aa7920b9000378226368215cd`
  - `assets/actors/aren-abyss-pixelsnapper-source.png` (`266×84`, `24` opaque colors) — SHA256 `9c58628d5759aae9ecbb1f7ca992093b65d68a5710d70d6388629a3ab0902721`
  - `assets/actors/aren-pixelsnapper-source.png` (`307×102`, `22` opaque colors) — unchanged SHA256 `fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1`

## Executed Automated & Graphical Checks

| Check / Suite | Result | Assertions / Notes | Log |
| --- | --- | --- | --- |
| `tools/bake_aren_art.gd` | PASS (`exit 0`) | 3 × `2112×384` atlases + 3 × `32×32` portraits (`error=0`) | stdout |
| `validate_pixel_sheet.gd` (3 Aren atlases) | PASS (`valid: true`) | `aren-atlas` (22c), `aren-dual-atlas` (24c), `aren-long-atlas` (24c); `0` empty cells, `0` partial alpha | stdout |
| `aren_pixel_art` | PASS (`exit 0`) | `348` assertions, `0` failures | [aren_pixel_art.log](aren_pixel_art.log) |
| `ascension_reveal` | PASS (`exit 0`) | `29` assertions, `0` failures (phases, time_scale independence, 200ms skip guard, Escape/companion chaining, DEV occlusion, mute, save purity) | [ascension_reveal.log](ascension_reveal.log) |
| `run_promotion` | PASS (`exit 0`) | `163` assertions, `0` failures | [run_promotion.log](run_promotion.log) |
| `integration_m2` (incl. `test_promotion_preview`) | PASS (`exit 0`) | `97` assertions, `0` failures | [integration_m2.log](integration_m2.log) |
| `progression_polish` | PASS (`exit 0`) | `15,407` assertions, `0` failures | [progression_polish.log](progression_polish.log) |
| `debug_panel` (protected) | PASS (`exit 0`) | `140` assertions, `0` failures | [debug_panel.log](debug_panel.log) |
| `debug-graphical` (`1280×720`) | PASS (`exit 0`) | `116` assertions, `0` failures | [debug-graphical.log](debug-graphical.log) |
| `pixel_character` | PASS (`exit 0`) | `789` assertions, `0` failures | [pixel_character.log](pixel_character.log) |
| `unit` | PASS (`exit 0`) | `751` assertions, `0` failures | [unit.log](unit.log) |
| `abilities` | PASS (`exit 0`) | `700` assertions, `0` failures | [abilities.log](abilities.log) |
| `combat_feedback` | PASS (`exit 0`) | `37` assertions, `0` failures | [combat_feedback.log](combat_feedback.log) |

## Real `640×360` Engine Captures
- [promotion-choice-aren.png](promotion-choice-aren.png) — Promotion Choice screen showing Aren's real Pixel Snapper **Swordmaster** and **Abyss Swordsman** sprites + live sword arcs.
- [ascension-reveal-swordmaster-morph.png](ascension-reveal-swordmaster-morph.png) — Fire-Emblem Ascension Reveal mid-transformation (`0.68s`) with localized golden light pillar and pixel-diamond burst.
- [ascension-reveal-swordmaster-hold.png](ascension-reveal-swordmaster-hold.png) — Swordmaster celebration hold (`1.45s`) with `2×` promoted sprite, `2×` promoted portrait, and stats.
- [ascension-reveal-abyss-hold.png](ascension-reveal-abyss-hold.png) — Abyss Swordsman celebration hold (`1.45s`) with abyssal frame, greatsword sprite, and `2×` promoted portrait.
- [combat-swordmaster-aren.png](combat-swordmaster-aren.png) — Live Aetheran Coast combat with promoted Swordmaster Aren.
- [combat-abyss-aren.png](combat-abyss-aren.png) — Live Aetheran Coast combat with promoted Abyss Swordsman Aren.

## Limitations & Pending Human Acceptance
- No new Windows `.exe` export was built in this slice; launch current source via `Play Debug.cmd`.
- Running `tools/run_validation.ps1` directly inside the Windows sandbox triggers a known Godot `--import` `get_system_dir` `HRESULT` log error (exit 0) blocked by sandboxed `FOLDERID_Documents`; individual suites and graphical checks ran directly through pinned Godot 4.5 with isolated `APPDATA`.
- Human aesthetic/listening acceptance of the Ascension Reveal pacing, heroic/abyssal fanfare audio, and promoted combat silhouettes remains open (`待人工验收`).
