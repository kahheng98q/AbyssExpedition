# Neris style: persistent reference for this user

This is the default look for new characters created with this skill, unless the current user request selects another style. It persists across chats; do not depend on remembering the original conversation. The user specifically rejected a later tall, slender swordsman with fine shaded hair/armor as a match. That character's identity can be reused when requested, but its rendering is not the target.

## Bundled visual sources

- **Pixel/style authority:** [images/neris-style-native.png](images/neris-style-native.png). The exact four-view Pixel Snapper PNG applied to Neris: 278×94, front/right/back/left, 22 measured opaque RGB colors from the 24-color setting, binary alpha. SHA256 `d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05`.
- **Optional design detail reference:** [images/neris-design-source.png](images/neris-design-source.png), 2172×724. High-resolution source used for that cleanup, not a second pixel-grid standard. SHA256 `85f2e91d1cc60035088b1ce79fcc604a4c4aaa1d8749e62ffae81673955c9f89`.

View the native reference before creating the art. Include it in the generation/edit request through the tool's actual reference-image input, using its resolved absolute path. Include the design source only when needed for clothing/equipment readability; the native file wins on pixel size and shading complexity. Keep these files with the skill when packaging or moving it. They are user-session reference artwork, not third-party generic style examples.

## What must match

| Aspect | Match to Neris | Drift to correct |
| --- | --- | --- |
| Proportions | Compact stylized adventurer, prominent head/headwear, short sturdy limbs, broad readable torso, simple boots/hands | Tall realistic/anime anatomy, small head, long thin legs or elongated torso |
| Pixel scale | One consistent square grid with clearly visible stepped clusters at native size | Fine painted texture, mixed pixel sizes, fake pixel filters, smooth outlines |
| Contour | Strong dark navy/near-black outline, mostly 1–2 native pixels where the reference supports it; distinct equipment silhouette | Thin gray outlines, fuzzy antialiasing, broken/noisy edges |
| Shading | Broad flat material clusters, typically 2–3 main tones per material, consistent upper-left highlights | Airbrushed gradients, many intermediate shades, specular streaks and tiny texture marks |
| Colors | Dark navy shadows, muted teal cloth, warm ivory highlights, brown leather; sparse gold/cyan accent logic | Uniform muddy gray/brown rendering, excessive highlights or saturation everywhere |
| Face/hair | Minimal readable features, a few purposeful clusters, large simple hair masses for uncovered heads | Individually rendered hair strands or detailed realistic facial anatomy |
| Views | Same elevated game-sprite viewpoint and body mass across front/right/back/left; same ground baseline | Perspective changes, realistic illustration turnarounds, inconsistent head/limb size |

These are style constraints, not a costume template: a swordsman can have uncovered hair, steel armor and a sword; a mage can have a staff. Do not put Neris's hood, bow or lantern on everyone. New materials may use compatible ramps. Use a 24-color budget as the initial default, allowing a deliberate change if the character requires it; count the exported colors. A palette count alone does not prove a style match.

Neris's visible crops are 54×85, 43×83, 51×84 and 50×83 pixels, including equipment/headwear. For comparable adult roster characters, use these as a scale reference, with ordinary bodies roughly in the same 80–85px height range and room for differing hats/weapons. Match apparent body scale, not merely PNG dimensions. The current game's 96×96 cell is padding/layout, not a demand for 96px-tall anatomy. Do not resample an oversized, slender drawing to force it into that box. A different species or explicitly requested scale may vary intentionally.

## Generation brief

Adapt the following to the actual role and requested output, and attach the native reference image:

> Create [character identity, role and equipment] as a different member of the same pixel-art cast as the attached Neris reference. Match its compact proportions, prominent head, short sturdy limbs, native pixel density, strong dark outline, broad flat color clusters, restrained material ramps and minimal facial detail. Preserve this new character's distinct identity. Use the same elevated game-sprite viewpoint and consistent front/right/back/left views on transparency, with a stable ground baseline. Match the reference's apparent body scale. Avoid elongated realistic anatomy, individually shaded hair strands, painterly gradients, antialiasing and fine-detail illustration. Target a clean 24-color palette, with discrete shadows and highlights.

For an existing character redesign, provide both images and label their roles explicitly: the existing image supplies identity/equipment; Neris supplies style/proportions/pixel treatment. For exact-source pixel cleanup, retain the source's design and follow the cleanup request instead of silently redesigning it.

### Diagonal (`SE` + `NE`) 8-direction expansion brief

When upgrading an already-approved 4-view hero (`S/E/N/W`) to 8 directions without altering its cardinal `idle0` sprites, attach both the hero's approved `*-pixelsnapper-source.png` and `neris-style-native.png` and adapt:

> Create a crisp 2D pixel-art character diagonal turnaround sheet showing EXACTLY 2 views side-by-side of the EXACT same character from the attached hero reference, strictly matching the compact stylized pixel proportions, 1–2px dark navy outer outlines, flat 2–3 tone material clusters, upper-left lighting, and muted coastal palette of the references.
> 1. LEFT: Front-Right 3/4 diagonal view (`SE`), angled 45° toward bottom-right, preserving exact hair/headgear, cloak, armor, tunic, boots staggered slightly in 3/4 depth, and weapon hand.
> 2. RIGHT: Back-Right 3/4 diagonal view (`NE`), angled 45° away toward top-right, showing back hair/headgear/cloak flowing with a subtle downward-curved 3/4 hem, staggered boots, and weapon protruding slightly on the right.
> Include subtle 3/4 top-down depth cues (visible crown/shoulder top plane and gently curved bottom hems) on the exact same horizontal ground baseline and `~80–85px` apparent body height. Solid pure white (`#FFFFFF`) background ONLY; zero ground shadows, text, borders, or bright warning-orange/red.

Then clean via exterior white flood-fill + Sprite Fusion Pixel Snapper locked to the hero's exact cardinal hex palette (`--palette <HEX,...>`), mirror `SE -> SW` and `NE -> NW`, and preview all 8 views (`S | SE | E | NE | N | NW | W | SW`) beside Neris plus 6-frame `SE`/`NE` walk strips before integrating.

## Visual acceptance before delivery

1. Compare Neris and the candidate at their actual native pixel scale, on the same neutral backdrop, then at the same integer nearest-neighbor zoom. Label the references and candidate. Do not independently scale each character to hide a proportion mismatch.
2. Check head-to-body balance, limb length, torso width and apparent scale first. A compact silhouette should feel like the same cast without depending on matching teal clothes.
3. Check outline thickness, cluster size, material tone count, light direction, face/hair simplicity and all four views. If the result resembles the rejected slender, finely shaded swordsman, revise the generation using Neris before cleanup.
4. Run actual Pixel Snapper when needed, then repeat the visual comparison: it repairs off-grid pixels; it cannot shorten legs, redesign anatomy or make painted shading coherent. Preserve raw source and tool output. Check final dimensions, colors and alpha separately.
5. For artwork-only work, deliver the candidate native PNG and a clearly labeled comparison; keep the game unchanged. For authorized integration, also verify the actual engine display alongside Neris. If an automated visual check remains uncertain, disclose the specific difference; do not claim that style consistency is guaranteed by tests or by the tool.
