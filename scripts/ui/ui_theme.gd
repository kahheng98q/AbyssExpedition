class_name UITheme
extends RefCounted

# Unified presentation theme and 9-slice pixel-art helpers for Abyss Expedition.
# Presentation only: never owns gameplay state, RNG, saves, or simulation clocks.

const OUTLINE := Color("070d14")
const INK := Color("0b111b")
const PANEL := Color("14212c")
const GOLD := Color("d9b876")
const GOLD_BRIGHT := Color("f5e8c8")
const LIGHT := Color("f2e6cb")
const MUTED := Color("a6b8ba")
const TEAL := Color("85cfc2")
const MINT := Color("a9e8d2")
const CORAL := Color("ffaa80")
const VIOLET := Color("c6a6e8")

const DISPLAY_FONT_PATH := "res://assets/fonts/Almendra-Bold.ttf"
const BODY_FONT_PATH := "res://assets/fonts/Jersey15-Regular.ttf"
const UI_DIR := "res://assets/ui/"

static var _display_font: Font
static var _body_font: Font
static var _body_bold_font: Font
static var _textures: Dictionary = {}

static func _configure_pixel(font: FontFile) -> FontFile:
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.hinting = TextServer.HINTING_NONE
	font.multichannel_signed_distance_field = false
	font.generate_mipmaps = false
	return font

static func _configure_display(font: FontFile) -> FontFile:
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.hinting = TextServer.HINTING_NORMAL
	font.multichannel_signed_distance_field = false
	font.generate_mipmaps = false
	return font

static func display_font() -> Font:
	if _display_font == null:
		var raw := load(DISPLAY_FONT_PATH)
		if raw is FontFile:
			_display_font = _configure_display(raw.duplicate())
		else:
			_display_font = ThemeDB.fallback_font
	return _display_font

static func body_font() -> Font:
	if _body_font == null:
		var raw := load(BODY_FONT_PATH)
		if raw is FontFile:
			_body_font = _configure_pixel(raw.duplicate())
		else:
			_body_font = ThemeDB.fallback_font
	return _body_font

static func body_bold_font() -> Font:
	if _body_bold_font == null:
		var variation := FontVariation.new()
		variation.base_font = body_font()
		variation.variation_embolden = 0.25
		_body_bold_font = variation
	return _body_bold_font

static func _tex(filename: String) -> Texture2D:
	if not _textures.has(filename):
		_textures[filename] = load(UI_DIR + filename)
	return _textures[filename]

static func _nine_slice(filename: String, margin_h: int, margin_v: int, pad_h: int, pad_v: int, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _tex(filename)
	box.texture_margin_left = margin_h
	box.texture_margin_right = margin_h
	box.texture_margin_top = margin_v
	box.texture_margin_bottom = margin_v
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.modulate_color = modulate
	return box

static func panel_box(variant: String = "ornate", pad_h: int = 16, pad_v: int = 12) -> StyleBoxTexture:
	match variant:
		"alert":
			return _nine_slice("panel_alert.png", 10, 10, pad_h, pad_v)
		"abyss":
			return _nine_slice("panel_abyss.png", 10, 10, pad_h, pad_v)
		"surface":
			return _nine_slice("panel_surface.png", 6, 6, pad_h, pad_v)
		"selected":
			return _nine_slice("panel_card_selected.png", 6, 6, pad_h, pad_v)
		_:
			return _nine_slice("panel_ornate.png", 10, 10, pad_h, pad_v)

static func button_box(primary: bool, state: String, pad_h: int = 8, pad_v: int = 5) -> StyleBoxTexture:
	if state == "disabled":
		return _nine_slice("button_disabled.png", 6, 6, pad_h, pad_v)
	var prefix := "button_primary_" if primary else "button_"
	var file := prefix + (state if state in ["normal", "hover", "pressed"] else "normal") + ".png"
	return _nine_slice(file, 6, 6, pad_h, pad_v)

static func focus_box() -> StyleBoxTexture:
	return _nine_slice("button_focus.png", 6, 6, 0, 0)

static func input_box(pad_h: int = 6, pad_v: int = 4) -> StyleBoxTexture:
	return _nine_slice("input_field.png", 6, 6, pad_h, pad_v)

static func bar_frame_box() -> StyleBoxTexture:
	return _nine_slice("bar_frame.png", 3, 3, 2, 2)

static func bar_fill_box(tint: Color) -> StyleBoxTexture:
	var box := _nine_slice("bar_fill.png", 2, 2, 0, 0, tint)
	return box

static func _body_size(requested: int) -> int:
	# Jersey 15 has a compact x-height; scaling small sizes up by +2px (min 12px)
	# snaps glyphs cleanly to its native pixel grid with zero pinched digits.
	return clampi(requested + 2, 12, 24)

static func make_game_theme() -> Theme:
	var t := Theme.new()
	var body := body_font()
	t.default_font = body
	t.default_font_size = 14

	t.set_font("font", "Label", body)
	t.set_color("font_color", "Label", LIGHT)
	t.set_color("font_shadow_color", "Label", OUTLINE)
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	t.set_font("font", "Button", body)
	t.set_font_size("font_size", "Button", 14)
	t.set_color("font_color", "Button", LIGHT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", GOLD_BRIGHT)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.25))
	t.set_color("font_outline_color", "Button", OUTLINE)
	t.set_constant("outline_size", "Button", 1)
	for state in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "Button", button_box(false, state, 8, 5))
	t.set_stylebox("focus", "Button", focus_box())

	t.set_stylebox("panel", "PanelContainer", panel_box("surface", 8, 8))

	t.set_font("font", "LineEdit", body)
	t.set_font_size("font_size", "LineEdit", 14)
	t.set_color("font_color", "LineEdit", LIGHT)
	t.set_color("font_placeholder_color", "LineEdit", MUTED.darkened(0.2))
	t.set_stylebox("normal", "LineEdit", input_box(6, 4))
	t.set_stylebox("focus", "LineEdit", focus_box())

	t.set_stylebox("panel", "TooltipPanel", panel_box("surface", 8, 6))
	t.set_font("font", "TooltipLabel", body)
	t.set_font_size("font_size", "TooltipLabel", 13)
	t.set_color("font_color", "TooltipLabel", LIGHT)

	t.set_stylebox("background", "ProgressBar", bar_frame_box())
	t.set_stylebox("fill", "ProgressBar", bar_fill_box(MINT))

	var scroll_bg := StyleBoxFlat.new()
	scroll_bg.bg_color = Color("0a121a")
	scroll_bg.content_margin_left = 3
	scroll_bg.content_margin_right = 3
	var scroll_grab := StyleBoxFlat.new()
	scroll_grab.bg_color = Color("4a626e")
	var scroll_grab_hi := StyleBoxFlat.new()
	scroll_grab_hi.bg_color = GOLD
	t.set_stylebox("scroll", "VScrollBar", scroll_bg)
	t.set_stylebox("grabber", "VScrollBar", scroll_grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", scroll_grab_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", scroll_grab_hi)

	t.set_constant("separation", "VBoxContainer", 5)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("h_separation", "GridContainer", 6)
	t.set_constant("v_separation", "GridContainer", 6)
	return t

static func make_dev_theme() -> Theme:
	# Clean, compact developer theme for the protected F9 DEV panel:
	# crisp pixel body font without ornate fantasy frames.
	var t := Theme.new()
	var body := body_font()
	t.default_font = body
	t.default_font_size = 14
	t.set_color("font_color", "Label", Color("dce8ee"))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("16262f") if state == "normal" else (Color("243c48") if state in ["hover", "pressed", "focus"] else Color("101920"))
		box.border_color = Color("7de0d0") if state == "focus" else (Color("5c9aa2") if state == "hover" else Color("385963"))
		box.set_border_width_all(2 if state == "focus" else 1)
		box.content_margin_left = 6
		box.content_margin_right = 6
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		t.set_stylebox(state, "Button", box)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("0d1820")
	panel.border_color = Color("3a5e69")
	panel.set_border_width_all(1)
	panel.set_content_margin_all(8)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t

static func style_title(item: Label, font_size: int = 24, color: Color = GOLD) -> Label:
	item.add_theme_font_override("font", display_font())
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_shadow_color", OUTLINE)
	item.add_theme_constant_override("shadow_offset_x", 1)
	item.add_theme_constant_override("shadow_offset_y", 2)
	item.add_theme_color_override("font_outline_color", OUTLINE)
	item.add_theme_constant_override("outline_size", 2)
	return item

static func style_label(item: Label, font_size: int = 12, color: Color = LIGHT) -> Label:
	item.add_theme_font_override("font", body_font())
	item.add_theme_font_size_override("font_size", _body_size(font_size))
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_shadow_color", OUTLINE)
	item.add_theme_constant_override("shadow_offset_x", 1)
	item.add_theme_constant_override("shadow_offset_y", 1)
	return item

static func ornate_divider(parent: Node, tint: Color = Color.WHITE) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0, 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate = tint
	for side in 2:
		var line := TextureRect.new()
		line.texture = _tex("divider_line.png")
		line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		line.stretch_mode = TextureRect.STRETCH_SCALE
		line.custom_minimum_size = Vector2(12, 3)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		if side == 0:
			var diamond := TextureRect.new()
			diamond.texture = _tex("divider_diamond.png")
			diamond.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			diamond.custom_minimum_size = Vector2(11, 7)
			diamond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			diamond.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(diamond)
	parent.add_child(row)
	return row

static func apply_primary_button(item: Button) -> Button:
	item.add_theme_stylebox_override("normal", button_box(true, "normal", 9, 5))
	item.add_theme_stylebox_override("hover", button_box(true, "hover", 9, 5))
	item.add_theme_stylebox_override("pressed", button_box(true, "pressed", 9, 5))
	item.add_theme_stylebox_override("disabled", button_box(true, "disabled", 9, 5))
	item.add_theme_color_override("font_color", GOLD_BRIGHT)
	item.add_theme_color_override("font_hover_color", Color.WHITE)
	return item
