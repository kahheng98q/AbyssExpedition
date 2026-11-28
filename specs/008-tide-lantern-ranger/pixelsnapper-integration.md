# 008 · Approved Pixel Snapper artwork integration

2026-11-27: User explicitly said "proceed apply to code" after the standalone Pixel Snapper comparison. This resumes integration and supersedes the prior art-only stop for this request.

Use the 24-color-setting PNG without repainting/rescaling: actual 22 opaque colors verified from PNG/Godot, 278x94 four-view strip, binary alpha. Retain the exact source and hash. Pack foot-aligned crops into 96x96 cells, 22 columns x4 directions, preserving existing 88-frame state timing. Idle0 must exactly reproduce source pixels. Use basic integer cutout motions for breathing, cloth/feet, bow pull/release, recoil and collapse, not an invented replacement design.

Keep stats, acquisition, collisions and saves unchanged. Retain companion/promoted identity. Arrow launch height is a visual offset only, decaying to zero at impact; logical trajectory and damage stay unchanged. Native full-body art appears larger than the prior small redraw; preserve detail rather than silently shrinking it.

- [x] Inspect current source and approved PNG; establish bounded acceptance.
- [x] Pack approved art, add basic state frames and portrait, retain reproducible source.
- [x] Configure native size/marker and visual arrow launch height.
- [x] Source pixel identity, alpha/palette, actual damage, promotion/companion and protected DEV checks.
- [x] Real source graphics, apply to actual project, and verify installed behavior.
- [x] Update dashboard/overview/README/provenance/evidence.
- [ ] Human art/balance and dense performance acceptance (separate from automation).

Evidence: [results](../../docs/validation/neris-pixelsnapper-20261127/results.md). Human acceptance remains open; no claim of all-repository green.
