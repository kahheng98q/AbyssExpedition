extends SceneTree

# Deterministic 9-slice pixel-art UI kit baker for Abyss Expedition.
# Follows docs/art-direction.md: binary alpha (0/255), 1px dark-navy outer contours,
# upper-left lighting, aged-gold/weathered-brass & dark-slate palette, 1:1 native texel density.

const OUT_DIR := "res://assets/ui"

const TRANSPARENT := Color(0, 0, 0, 0)
const OUTLINE := Color("070d14")
const INK := Color("0b131c")
const SLATE_DARK := Color("0f1a24")
const SLATE_MID := Color("14222e")
const SLATE_HOVER := Color("203542")
const SLATE_PRESSED := Color("101b24")
const SLATE_DISABLED := Color("101720")
const SLATE_EDGE_DARK := Color("243742")
const SLATE_EDGE := Color("3d5662")
const SLATE_EDGE_HI := Color("628492")

const GOLD_DARK := Color("5c4426")
const GOLD_MID := Color("9a7943")
const GOLD_BRIGHT := Color("d9b876")
const GOLD_PALE := Color("f5e8c8")

const PRIMARY_DARK := Color("42321e")
const PRIMARY_MID := Color("654d30")
const PRIMARY_HI := Color("82643d")
const PRIMARY_HOVER := Color("80613b")
const PRIMARY_HOVER_HI := Color("a37e4d")
const PRIMARY_PRESSED := Color("493924")

const ALERT_DARK := Color("592c22")
const ALERT_MID := Color("a3533d")
const ALERT_HI := Color("e68c6b")
const ALERT_PALE := Color("ffd0b5")

const ABYSS_DARK := Color("33214d")
const ABYSS_MID := Color("664594")
const ABYSS_HI := Color("a57ae0")
const ABYSS_PALE := Color("dfc8fa")

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	bake_ornate_panel("panel_ornate.png", SLATE_MID, GOLD_DARK, GOLD_MID, GOLD_BRIGHT, GOLD_PALE)
	bake_ornate_panel("panel_alert.png", Color("161922"), ALERT_DARK, ALERT_MID, ALERT_HI, ALERT_PALE)
	bake_ornate_panel("panel_abyss.png", Color("131624"), ABYSS_DARK, ABYSS_MID, ABYSS_HI, ABYSS_PALE)
	bake_surface_panel("panel_surface.png", SLATE_MID, SLATE_EDGE_DARK, SLATE_EDGE, SLATE_EDGE_HI, false)
	bake_surface_panel("panel_card_selected.png", Color("1d323a"), GOLD_DARK, GOLD_MID, GOLD_BRIGHT, true)
	bake_button("button_normal.png", SLATE_MID, SLATE_HOVER, SLATE_DARK, SLATE_EDGE, SLATE_EDGE_HI, SLATE_EDGE_DARK, false, false)
	bake_button("button_hover.png", SLATE_HOVER, Color("2b4654"), SLATE_MID, GOLD_MID, GOLD_BRIGHT, GOLD_DARK, false, true)
	bake_button("button_pressed.png", SLATE_PRESSED, SLATE_DARK, SLATE_DARK, GOLD_DARK, GOLD_MID, GOLD_DARK, true, false)
	bake_button("button_disabled.png", SLATE_DISABLED, SLATE_DISABLED, SLATE_DISABLED, Color("243038"), Color("2c3a44"), Color("1b242b"), false, false)
	bake_button("button_primary_normal.png", PRIMARY_MID, PRIMARY_HI, PRIMARY_DARK, GOLD_MID, GOLD_BRIGHT, GOLD_DARK, false, true)
	bake_button("button_primary_hover.png", PRIMARY_HOVER, PRIMARY_HOVER_HI, PRIMARY_MID, GOLD_BRIGHT, GOLD_PALE, GOLD_MID, false, true)
	bake_button("button_primary_pressed.png", PRIMARY_PRESSED, PRIMARY_DARK, PRIMARY_DARK, GOLD_DARK, GOLD_MID, GOLD_DARK, true, false)
	bake_focus_frame("button_focus.png", GOLD_PALE, GOLD_BRIGHT)
	bake_input_field("input_field.png")
	bake_bar_frame("bar_frame.png")
	bake_bar_fill("bar_fill.png")
	bake_divider_parts()
	print("UI_KIT_BAKED: 18 textures -> " + OUT_DIR)
	quit(0)

func new_canvas(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(TRANSPARENT)
	return img

func save_png(img: Image, filename: String) -> void:
	var path := OUT_DIR + "/" + filename
	var err := img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		printerr("Failed to save " + path + ": " + str(err))
		quit(1)

func fill_rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				img.set_pixel(px, py, color)

func stroke_rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for px in range(x, x + w):
		img.set_pixel(px, y, color)
		img.set_pixel(px, y + h - 1, color)
	for py in range(y, y + h):
		img.set_pixel(x, py, color)
		img.set_pixel(x + w - 1, py, color)

func put(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, color)

func bake_ornate_panel(filename: String, fill: Color, metal_dark: Color, metal_mid: Color, metal_hi: Color, rivet: Color) -> void:
	var s := 32
	var img := new_canvas(s, s)
	# Cut 1px outer corners for crisp chamfered pixel silhouette.
	fill_rect(img, 1, 1, s - 2, s - 2, fill)
	# Outer dark-navy contour.
	stroke_rect(img, 1, 0, s - 2, s, OUTLINE)
	stroke_rect(img, 0, 1, s, s - 2, OUTLINE)
	put(img, 0, 0, TRANSPARENT)
	put(img, s - 1, 0, TRANSPARENT)
	put(img, 0, s - 1, TRANSPARENT)
	put(img, s - 1, s - 1, TRANSPARENT)
	put(img, 1, 1, OUTLINE)
	put(img, s - 2, 1, OUTLINE)
	put(img, 1, s - 2, OUTLINE)
	put(img, s - 2, s - 2, OUTLINE)
	# Primary metallic frame (2px inset).
	for px in range(3, s - 3):
		put(img, px, 1, metal_hi)
		put(img, px, 2, metal_mid)
		put(img, px, s - 3, metal_dark)
		put(img, px, s - 2, metal_mid)
	for py in range(3, s - 3):
		put(img, 1, py, metal_hi)
		put(img, 2, py, metal_mid)
		put(img, s - 3, py, metal_dark)
		put(img, s - 2, py, metal_mid)
	# Dark recessed groove separating outer frame and inner panel.
	stroke_rect(img, 3, 3, s - 6, s - 6, OUTLINE)
	# Subtle inner highlight on top/left, shadow on bottom/right.
	for px in range(4, s - 4):
		put(img, px, 4, fill.lightened(0.08))
		put(img, px, s - 5, fill.darkened(0.22))
	for py in range(4, s - 4):
		put(img, 4, py, fill.lightened(0.05))
		put(img, s - 5, py, fill.darkened(0.18))
	# Ornamental L-shaped corner brackets + rivets in all 4 corners (within 9px margin).
	for corner: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var ox: int = 0 if corner.x > 0 else s - 1
		var oy: int = 0 if corner.y > 0 else s - 1
		var dx: int = corner.x
		var dy: int = corner.y
		# Outer bracket arms (length 7px).
		for i in range(2, 9):
			put(img, ox + dx * i, oy + dy * 1, metal_hi if dy > 0 else metal_mid)
			put(img, ox + dx * i, oy + dy * 2, metal_mid)
			put(img, ox + dx * 1, oy + dy * i, metal_hi if dx > 0 else metal_mid)
			put(img, ox + dx * 2, oy + dy * i, metal_mid)
		# Inner corner finial (3x3 accent).
		put(img, ox + dx * 2, oy + dy * 2, rivet)
		put(img, ox + dx * 3, oy + dy * 2, metal_hi)
		put(img, ox + dx * 2, oy + dy * 3, metal_hi)
		put(img, ox + dx * 4, oy + dy * 4, metal_mid)
		put(img, ox + dx * 5, oy + dy * 4, metal_dark)
		put(img, ox + dx * 4, oy + dy * 5, metal_dark)
		# End-cap rivets at arm tips.
		put(img, ox + dx * 8, oy + dy * 2, rivet)
		put(img, ox + dx * 2, oy + dy * 8, rivet)
	save_png(img, filename)

func bake_surface_panel(filename: String, fill: Color, edge_dark: Color, edge_mid: Color, edge_hi: Color, gilded: bool) -> void:
	var s := 24
	var img := new_canvas(s, s)
	fill_rect(img, 1, 1, s - 2, s - 2, fill)
	stroke_rect(img, 0, 0, s, s, OUTLINE)
	put(img, 0, 0, TRANSPARENT)
	put(img, s - 1, 0, TRANSPARENT)
	put(img, 0, s - 1, TRANSPARENT)
	put(img, s - 1, s - 1, TRANSPARENT)
	put(img, 1, 1, OUTLINE)
	put(img, s - 2, 1, OUTLINE)
	put(img, 1, s - 2, OUTLINE)
	put(img, s - 2, s - 2, OUTLINE)
	# Beveled border.
	for px in range(2, s - 2):
		put(img, px, 1, edge_hi)
		put(img, px, s - 2, edge_dark)
		put(img, px, 2, fill.lightened(0.06))
		put(img, px, s - 3, fill.darkened(0.2))
	for py in range(2, s - 2):
		put(img, 1, py, edge_hi if py < s - 3 else edge_mid)
		put(img, s - 2, py, edge_mid if py > 2 else edge_hi)
	# Corner pips / gilded diamonds.
	var pip := GOLD_PALE if gilded else edge_hi
	for c in [Vector2i(2, 2), Vector2i(s - 3, 2), Vector2i(2, s - 3), Vector2i(s - 3, s - 3)]:
		put(img, c.x, c.y, pip)
		if gilded:
			put(img, c.x + (1 if c.x < 4 else -1), c.y, edge_hi)
			put(img, c.x, c.y + (1 if c.y < 4 else -1), edge_hi)
	save_png(img, filename)

func bake_button(filename: String, fill: Color, top_hi: Color, bot_sh: Color, border_mid: Color, border_hi: Color, border_dark: Color, pressed: bool, rivets: bool) -> void:
	var s := 24
	var img := new_canvas(s, s)
	fill_rect(img, 1, 1, s - 2, s - 2, fill)
	stroke_rect(img, 0, 0, s, s, OUTLINE)
	put(img, 0, 0, TRANSPARENT)
	put(img, s - 1, 0, TRANSPARENT)
	put(img, 0, s - 1, TRANSPARENT)
	put(img, s - 1, s - 1, TRANSPARENT)
	put(img, 1, 1, OUTLINE)
	put(img, s - 2, 1, OUTLINE)
	put(img, 1, s - 2, OUTLINE)
	put(img, s - 2, s - 2, OUTLINE)
	# Rim.
	for px in range(2, s - 2):
		put(img, px, 1, border_dark if pressed else border_hi)
		put(img, px, s - 2, border_mid if pressed else border_dark)
	for py in range(2, s - 2):
		put(img, 1, py, border_dark if pressed else border_hi)
		put(img, s - 2, py, border_dark if not pressed else border_mid)
	# Inner bevel / tactile ledge.
	if pressed:
		for px in range(2, s - 2):
			put(img, px, 2, bot_sh)
			put(img, px, 3, bot_sh)
	else:
		for px in range(2, s - 2):
			put(img, px, 2, top_hi)
			put(img, px, s - 3, bot_sh)
			put(img, px, s - 4, bot_sh.lerp(fill, 0.35))
	if rivets:
		var dot := GOLD_PALE if border_hi == GOLD_PALE or border_hi == GOLD_BRIGHT else border_hi
		put(img, 3, 3, dot)
		put(img, s - 4, 3, dot)
		put(img, 3, s - 4, border_mid)
		put(img, s - 4, s - 4, border_mid)
	save_png(img, filename)

func bake_focus_frame(filename: String, bright: Color, mid: Color) -> void:
	var s := 24
	var img := new_canvas(s, s)
	# Crisp 5px corner reticles so keyboard focus pops cleanly without hiding button chrome.
	for corner: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var ox: int = 0 if corner.x > 0 else s - 1
		var oy: int = 0 if corner.y > 0 else s - 1
		var dx: int = corner.x
		var dy: int = corner.y
		for i in range(0, 5):
			var c := bright if i < 3 else mid
			put(img, ox + dx * i, oy, c)
			put(img, ox, oy + dy * i, c)
		put(img, ox + dx * 1, oy + dy * 1, bright)
	save_png(img, filename)

func bake_input_field(filename: String) -> void:
	var s := 24
	var img := new_canvas(s, s)
	fill_rect(img, 1, 1, s - 2, s - 2, INK)
	stroke_rect(img, 0, 0, s, s, OUTLINE)
	for px in range(1, s - 1):
		put(img, px, 1, SLATE_EDGE_DARK)
		put(img, px, 2, Color("070c12"))
		put(img, px, s - 2, SLATE_EDGE)
	for py in range(1, s - 1):
		put(img, 1, py, SLATE_EDGE_DARK)
		put(img, s - 2, py, SLATE_EDGE)
	save_png(img, filename)

func bake_bar_frame(filename: String) -> void:
	var w := 16
	var h := 10
	var img := new_canvas(w, h)
	fill_rect(img, 1, 1, w - 2, h - 2, Color("0a131c"))
	stroke_rect(img, 0, 0, w, h, OUTLINE)
	for px in range(1, w - 1):
		put(img, px, 1, Color("1b2b36"))
		put(img, px, h - 2, Color("38505c"))
	for py in range(1, h - 1):
		put(img, 1, py, Color("223440"))
		put(img, w - 2, py, Color("2e434f"))
	save_png(img, filename)

func bake_bar_fill(filename: String) -> void:
	var w := 8
	var h := 6
	var img := new_canvas(w, h)
	# Neutral white/light-gray ramp so StyleBoxTexture.modulate_color tints cleanly.
	fill_rect(img, 0, 0, w, h, Color("e6ecee"))
	for px in range(0, w):
		put(img, px, 0, Color.WHITE)
		put(img, px, h - 1, Color("a6b4bc"))
	save_png(img, filename)

func bake_divider_parts() -> void:
	# 1x3 hairline (dark outline / weathered brass / dark outline) for clean horizontal stretching.
	var line := new_canvas(4, 3)
	for px in range(4):
		put(line, px, 0, OUTLINE)
		put(line, px, 1, GOLD_MID)
		put(line, px, 2, OUTLINE)
	save_png(line, "divider_line.png")
	# 11x7 central pixel diamond medallion (never stretched).
	var img := new_canvas(11, 7)
	var cx := 5
	var cy := 3
	put(img, 0, cy, GOLD_DARK)
	put(img, 1, cy, GOLD_BRIGHT)
	put(img, 9, cy, GOLD_BRIGHT)
	put(img, 10, cy, GOLD_DARK)
	for dy in range(-3, 4):
		var span := 3 - absi(dy)
		for dx in range(-span, span + 1):
			var c := GOLD_MID
			if absi(dx) == span:
				c = OUTLINE if absi(dy) == 3 else GOLD_DARK
			elif dy < 0 and dx <= 0:
				c = GOLD_PALE
			elif absi(dx) + absi(dy) <= 1:
				c = GOLD_BRIGHT
			put(img, cx + dx, cy + dy, c)
	save_png(img, "divider_diamond.png")
