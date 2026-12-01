extends Button

var definition: Resource
var rank: int = 0
var slot: int = 0
var melee: bool = false
var highlight: float = 0.0
var motion: Tween
var view: Dictionary = {}
var primary_lines: PackedStringArray = []

func _ready() -> void:
	custom_minimum_size = Vector2(168, 198)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Button keeps native keyboard/accessibility semantics; art supplies visible text.
	text = definition.label
	tooltip_text = definition.label + "\n" + definition.effect_preview() + "\nThis expedition only. Equal-weight eligible pool; badges show effect category."
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	mouse_entered.connect(func(): grab_focus(); animate_focus())
	mouse_exited.connect(animate_focus)
	focus_entered.connect(animate_focus)
	focus_exited.connect(animate_focus)
	ProgressionStyle.appear(self, slot * 0.035)
	refresh_view()

func refresh_view() -> void:
	primary_lines = view.get("primary_lines", ProgressionStyle.effect_lines(definition, melee))
	if not view.is_empty():
		rank = view.rank
		tooltip_text = definition.label + "\n" + "\n".join(primary_lines) + "\nDetails: per-member effects and conditions. This expedition only."
	queue_redraw()

func animate_focus() -> void:
	queue_redraw()
	if motion: motion.kill()
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	motion.tween_property(self, "highlight", 1.0 if has_focus() or is_hovered() else 0.0, 0.10)
	motion.tween_method(func(_value): queue_redraw(), 0.0, 1.0, 0.01)

func _process(_delta: float) -> void:
	if motion and motion.is_running(): queue_redraw()

func line(value: String, y: float, font_size: int, color: Color, use_display: bool = false) -> void:
	var font := UITheme.display_font() if use_display else UITheme.body_font()
	var px_size := font_size if use_display else UITheme._body_size(font_size)
	var width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	while width > size.x - 16 and px_size > 10:
		px_size -= 1
		width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	var pos := Vector2(floorf(maxf(8, (size.x - width) / 2)), y)
	draw_string(font, pos + Vector2(1, 1), value, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, px_size, UITheme.OUTLINE)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, px_size, color)

func centered_in_box(value: String, x0: float, box_w: float, y: float, font_size: int, color: Color) -> void:
	var font := UITheme.body_font()
	var px_size := UITheme._body_size(font_size)
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	while width > box_w - 4 and px_size > 10:
		px_size -= 1
		width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	var pos := Vector2(floorf(x0 + maxf(2.0, (box_w - width) / 2.0)), y)
	draw_string(font, pos + Vector2(1, 1), value, HORIZONTAL_ALIGNMENT_LEFT, box_w - 4, px_size, UITheme.OUTLINE)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, box_w - 4, px_size, color)

func stat_line(value: String, y: float, font_size: int, accent: Color) -> void:
	var font := UITheme.body_font()
	var px_size := UITheme._body_size(font_size)
	var max_w := size.x - 24.0
	var full_w := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	while full_w > max_w and px_size > 10:
		px_size -= 1
		full_w = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	var sep := " > "
	var split_idx := value.find(sep)
	var start_x := floorf(maxf(12.0, (size.x - full_w) / 2.0))
	if split_idx < 0:
		draw_string(font, Vector2(start_x + 1, y + 1), value, HORIZONTAL_ALIGNMENT_LEFT, max_w, px_size, UITheme.OUTLINE)
		draw_string(font, Vector2(start_x, y), value, HORIZONTAL_ALIGNMENT_LEFT, max_w, px_size, ProgressionStyle.TEXT)
		return
	var left_part := value.substr(0, split_idx)
	var right_part := value.substr(split_idx)
	var left_w := font.get_string_size(left_part, HORIZONTAL_ALIGNMENT_LEFT, -1, px_size).x
	draw_string(font, Vector2(start_x + 1, y + 1), left_part, HORIZONTAL_ALIGNMENT_LEFT, max_w, px_size, UITheme.OUTLINE)
	draw_string(font, Vector2(start_x, y), left_part, HORIZONTAL_ALIGNMENT_LEFT, max_w, px_size, ProgressionStyle.TEXT)
	draw_string(font, Vector2(start_x + left_w + 1, y + 1), right_part, HORIZONTAL_ALIGNMENT_LEFT, max_w - left_w, px_size, UITheme.OUTLINE)
	draw_string(font, Vector2(start_x + left_w, y), right_part, HORIZONTAL_ALIGNMENT_LEFT, max_w - left_w, px_size, accent.lightened(0.15))

func _draw() -> void:
	if definition == null: return
	var accent: Color = ProgressionStyle.tint(definition.id)
	var focused := has_focus() or highlight > 0.45
	# Outer dark-navy pixel contour & beveled slate interior.
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.OUTLINE)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("111e29").lerp(Color("1f333f"), highlight))
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("46606c").lerp(accent, highlight), false, 1)
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color("09121a"), false, 1)
	# Recessed upper header strip.
	draw_rect(Rect2(3, 5, size.x - 6, 20), Color("0d1822").lerp(Color("142430"), highlight))
	draw_rect(Rect2(3, 25, size.x - 6, 1), Color("253945").lerp(accent.darkened(0.35), highlight))
	# Top accent stripe & focus gold frame / chevron.
	draw_rect(Rect2(2, 2, size.x - 4, 3), accent)
	if has_focus():
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), UITheme.GOLD_BRIGHT, false, 1)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 18, 11), Vector2(size.x - 8, 11), Vector2(size.x - 13, 17)]), UITheme.GOLD_BRIGHT)
	# Corner brass/accent rivets.
	var rivet: Color = accent if highlight > 0.3 else UITheme.GOLD
	for pt in [Vector2(3, 3), Vector2(size.x - 5, 3), Vector2(3, size.y - 5), Vector2(size.x - 5, size.y - 5)]:
		draw_rect(Rect2(pt, Vector2(2, 2)), rivet)
	# Beveled pixel keycap [1/2/3].
	var keycap_tex := ProgressionStyle.keycap_texture()
	if keycap_tex != null:
		draw_texture(keycap_tex, Vector2(8, 7))
	else:
		draw_rect(Rect2(8, 7, 20, 16), UITheme.OUTLINE)
		draw_rect(Rect2(9, 8, 18, 14), accent.darkened(0.68))
	centered_in_box(str(slot + 1), 8.0, 20.0, 19.0, 10, accent)
	# Framed category header pill.
	var role_text: String = view.get("role", ProgressionStyle.category(definition))
	var pill_w := 74.0
	var pill_x := floorf((size.x - pill_w) / 2.0)
	draw_rect(Rect2(pill_x, 8, pill_w, 14), UITheme.OUTLINE)
	draw_rect(Rect2(pill_x + 1, 9, pill_w - 2, 12), Color("13212c"))
	draw_rect(Rect2(pill_x + 1, 9, pill_w - 2, 12), accent.darkened(0.42), false, 1)
	draw_rect(Rect2(pill_x - 5, 14, 2, 2), Color("9a7943"))
	draw_rect(Rect2(pill_x + pill_w + 3, 14, 2, 2), Color("9a7943"))
	centered_in_box(role_text, pill_x, pill_w, 19.0, 9, accent)
	# 54x54 ornate weathered-brass pixel medallion + category ring + 1:1 40x40 Pixel Snapper icon.
	var mx := floorf((size.x - 54.0) / 2.0)
	var my := 27.0
	var med_tex := ProgressionStyle.medallion_texture(focused)
	var ring_tex := ProgressionStyle.medallion_ring_texture()
	if med_tex != null:
		draw_texture(med_tex, Vector2(mx, my))
		if ring_tex != null:
			draw_texture(ring_tex, Vector2(mx, my), accent.lightened(0.18) if focused else accent.darkened(0.08))
	else:
		var center := Vector2(floorf(size.x / 2), 54)
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -24), center + Vector2(27, 0), center + Vector2(0, 24), center + Vector2(-27, 0)]), accent.darkened(0.82))
		draw_polyline(PackedVector2Array([center + Vector2(0, -24), center + Vector2(27, 0), center + Vector2(0, 24), center + Vector2(-27, 0), center + Vector2(0, -24)]), accent.darkened(0.35), 1)
	ProgressionStyle.draw_icon_40(self, definition.id, Vector2(mx + 7, my + 7), accent)
	# Card title & weathered-brass pixel divider with centered accent diamond.
	line(definition.label, 95, 18, UITheme.GOLD_BRIGHT, true)
	draw_rect(Rect2(22, 101, size.x - 44, 1), Color("5c4426"))
	var mid_x := floorf(size.x / 2.0)
	draw_rect(Rect2(mid_x - 1, 100, 3, 3), accent)
	draw_rect(Rect2(mid_x, 99, 1, 5), accent)
	# Dynamic-height recessed dark stat-change pill (1 to 3 primary lines, always clear of recipient at y=154).
	var count := mini(primary_lines.size(), 3)
	if count > 0:
		var pill_top := 107.0 if count == 1 else (106.0 if count == 2 else 105.0)
		var line_step := 13.0 if count <= 2 else 12.0
		var pill_h := 22.0 if count == 1 else (32.0 if count == 2 else 39.0)
		var first_y := 122.0 if count == 1 else (119.0 if count == 2 else 117.0)
		draw_rect(Rect2(10, pill_top, size.x - 20, pill_h), UITheme.OUTLINE)
		draw_rect(Rect2(11, pill_top + 1, size.x - 22, pill_h - 2), Color("0b151e"))
		draw_rect(Rect2(11, pill_top + 1, size.x - 22, pill_h - 2), Color("283e4b").lerp(accent.darkened(0.45), highlight), false, 1)
		for i in count:
			stat_line(primary_lines[i], first_y + float(i) * line_step, 10, accent)
	var recipients = " + ".join(view.get("recipient_names", PackedStringArray()))
	line(recipients if not recipients.is_empty() else "No recipients", 154, 9, ProgressionStyle.MUTED)
	var max_cap: int = definition.max_rank if definition is ActiveSkillDefinition else definition.max_stacks
	var capped = max_cap > 0
	line("RANK %d  >  %d%s" % [rank, view.get("next_rank", rank + 1), " / %d" % max_cap if capped else ""], 173, 10, accent)
	line(view.get("limit", "REPEATABLE" if not capped else "CAP %d" % max_cap), 184, 8, ProgressionStyle.MUTED)
	if capped:
		var start = (size.x - max_cap * 12) / 2
		for i in max_cap:
			draw_rect(Rect2(start + i * 12, 190, 8, 4), UITheme.OUTLINE)
			draw_rect(Rect2(start + i * 12 + 1, 191, 6, 2), accent if i < rank else (accent.darkened(0.3) if i == rank else Color("31404c")))
