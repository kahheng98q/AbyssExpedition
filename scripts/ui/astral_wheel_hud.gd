extends Control

# Presentation-only 1:1 native pixel Astral Wheel HUD widget on 640x360.
# Zero fractional scaling on 32x32 hero portraits; strictly driven by run.clock.tick.
const WHEEL_RECT := Rect2(8, 55, 116, 66)
const DIGIT_COLORS := {
	1: Color("c6a6e8"),
	2: Color("75c4b8"),
	3: Color("c4d5de"),
	4: Color("7ed4e6"),
	5: Color("e5b96b"),
	6: Color("a9e8d2"),
	7: Color("f3dc9e"),
}

var run
var last_tick: int = -1
var lock_flash_ticks: Array[int] = [-100, -100, -100]

func _ready() -> void:
	name = "AstralWheelHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func wheel_rect() -> Rect2:
	return WHEEL_RECT

func bind_run(expedition) -> void:
	run = expedition
	last_tick = -1
	lock_flash_ticks = [-100, -100, -100]
	if run != null and run.astral_wheel != null:
		run.astral_wheel.wheel_updated.connect(queue_redraw)
		run.astral_wheel.reel_locked.connect(_on_reel_locked)
		run.astral_wheel.limit_triggered.connect(_on_limit_triggered)
	queue_redraw()

func _on_reel_locked(index: int, _modulating: bool) -> void:
	if is_instance_valid(run) and index >= 0 and index < 3:
		lock_flash_ticks[index] = run.clock.tick
		queue_redraw()

func _on_limit_triggered(_hero_id: StringName, _title: String, _color: Color, _abyssal: bool, _relic_name: String) -> void:
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(run) or run.astral_wheel == null: return
	if run.clock.tick != last_tick:
		last_tick = run.clock.tick
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(run) or run.astral_wheel == null or not run.astral_wheel.enabled: return
	var wheel: AstralWheelService = run.astral_wheel
	var tick: int = run.clock.tick
	var font := UITheme.body_font()
	var bold := UITheme.body_bold_font()
	# --- 1. Main Wheel Frame (116x66 at 8,55) ---
	var border_color := Color("3d5662")
	var header_text := wheel.resonance_tier.to_upper()
	var header_color := UITheme.MUTED
	if wheel.abyssal_mode:
		border_color = UITheme.VIOLET
		header_text = "ABYSSAL"
		header_color = UITheme.VIOLET
	elif wheel.state == "modulating":
		var pulse := 0.5 + 0.5 * sin(float(tick) * 0.35)
		border_color = UITheme.GOLD.lerp(UITheme.GOLD_BRIGHT, pulse)
		header_text = "MODULATE!"
		header_color = UITheme.GOLD_BRIGHT
	elif wheel.resonance_tier == "surging":
		border_color = UITheme.GOLD
		header_color = UITheme.GOLD
	elif wheel.resonance_tier == "high":
		border_color = UITheme.TEAL
		header_color = UITheme.TEAL
	draw_rect(WHEEL_RECT, UITheme.OUTLINE)
	draw_rect(WHEEL_RECT.grow(-1), UITheme.PANEL)
	draw_rect(WHEEL_RECT.grow(-1), border_color, false, 1.0)
	# Top micro-header bar (y: 56..66).
	draw_rect(Rect2(10, 57, 112, 9), Color("0d1822"))
	draw_string(bold, Vector2(13, 65), "ASTRAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UITheme.GOLD)
	var status_w := font.get_string_size(header_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(bold, Vector2(floorf(120.0 - status_w), 65), header_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, header_color)
	# --- 2. Dual-Layer Reels: 3 Color-Coded Digits (y: 67..79) + 3 Exact 32x32 Native Portraits (y: 80..112) ---
	var xs := [14, 50, 86] # 3 slots of 32px with 4px gap -> 14..118 inside 8..124
	for i in range(3):
		var sx: float = float(xs[i])
		var digit: int = wheel.display_numbers[i]
		var digit_color: Color = DIGIT_COLORS.get(digit, UITheme.LIGHT)
		var is_locked: bool = wheel.locked[i] or wheel.state == "idle" or wheel.state == "resolve"
		var flash_age: int = tick - lock_flash_ticks[i]
		var flash_active: bool = flash_age >= 0 and flash_age < 10
		# Digit cell (32x12).
		var d_rect := Rect2(sx, 67, 32, 12)
		draw_rect(d_rect, Color("0a131c"))
		var d_border := UITheme.GOLD_BRIGHT if flash_active else (digit_color.darkened(0.35) if is_locked else Color("273944"))
		draw_rect(d_rect, d_border, false, 1.0)
		var d_text := str(digit)
		var d_w := bold.get_string_size(d_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var d_y_off: float = 0.0 if is_locked else float(((tick + i * 2) % 3) - 1)
		draw_string(bold, Vector2(floorf(sx + 16.0 - d_w * 0.5), 77.0 + d_y_off), d_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, digit_color)
		# Portrait cell (exact 32x32 native pixels — zero fractional scaling!).
		var p_rect := Rect2(sx, 80, 32, 32)
		draw_rect(p_rect, Color("0b151e"))
		var hero_id: StringName = wheel.display_portraits[i]
		var ch = run.catalog.characters.get(hero_id)
		if ch != null and ch.portrait != null:
			var mod := Color.WHITE if is_locked else Color(0.88, 0.92, 0.96, 0.92)
			draw_texture_rect(ch.portrait, p_rect, false, mod)
		var p_border := border_color if (wheel.state == "modulating" and i != 1) else (UITheme.GOLD_BRIGHT if flash_active else (Color("5a7380") if is_locked else Color("273944")))
		draw_rect(p_rect, p_border, false, 1.0)
	# --- 3. Bottom Kill-Charge Bar (y: 115..119) ---
	var bar_bg := Rect2(12, 115, 108, 4)
	draw_rect(bar_bg, Color("081018"))
	var ratio := clampf(wheel.charge / maxf(1.0, wheel.definition.charge_cost), 0.0, 1.0)
	if wheel.state != "idle": ratio = 1.0
	var fill_w := floorf(106.0 * ratio)
	if fill_w > 0.0:
		var bar_color := UITheme.VIOLET if wheel.abyssal_mode else (UITheme.GOLD if wheel.state == "modulating" else UITheme.TEAL)
		draw_rect(Rect2(13, 116, fill_w, 2), bar_color)
	# --- 4. Active Number Buff Pill (y: 124..137) ---
	var remaining := wheel.buff_remaining_ticks(tick)
	var relic_y: float = 124.0
	if remaining > 0 and not wheel.active_buff.is_empty():
		var buff_color: Color = wheel.active_buff.get("color", UITheme.GOLD)
		var secs: int = ceili(float(remaining) / 60.0)
		var pill_text := "%s %s %ds" % [String(wheel.active_buff.get("code", "")), String(wheel.active_buff.get("title", "")), secs]
		var pill_w := clampf(font.get_string_size(pill_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 12.0, 86.0, 154.0)
		var pill_rect := Rect2(8, 124, pill_w, 14)
		draw_rect(pill_rect, UITheme.OUTLINE)
		draw_rect(pill_rect.grow(-1), UITheme.PANEL)
		draw_rect(pill_rect.grow(-1), buff_color, false, 1.0)
		draw_rect(Rect2(9, 125, 3, 12), buff_color)
		draw_string(bold, Vector2(15, 135), pill_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, buff_color)
		relic_y = 141.0
	# --- 5. Collected Hero Relic Badges (16x16 pixel charms) ---
	if not wheel.relics.is_empty():
		for idx in range(wheel.relics.size()):
			var hid: StringName = wheel.relics[idx]
			var entry: Dictionary = wheel.relic_entries.get(hid, {})
			var accent := Color(String(entry.get("accent_hex", "f3dc9e")))
			var bx: float = 8.0 + float(idx) * 19.0
			var brect := Rect2(bx, relic_y, 16, 16)
			draw_rect(brect, UITheme.OUTLINE)
			draw_rect(brect.grow(-1), Color("162430"))
			draw_rect(brect.grow(-1), UITheme.GOLD, false, 1.0)
			# Mini jewel core + hero initial.
			draw_rect(Rect2(bx + 2, relic_y + 2, 12, 2), accent)
			var initial := String(hid).substr(0, 1).to_upper()
			var iw := bold.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(bold, Vector2(floorf(bx + 8.0 - iw * 0.5), relic_y + 13.0), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, accent)
	# --- 6. Non-Blocking Limit Break Callout Banner (lower-center below hero feet, zero overlap) ---
	if tick >= wheel.last_banner_born and tick < wheel.last_banner_until and wheel.last_banner_hero != &"":
		var age: int = tick - wheel.last_banner_born
		var left: int = wheel.last_banner_until - tick
		var alpha: float = clampf(minf(float(age) / 8.0, float(left) / 22.0), 0.0, 1.0)
		var banner_y: float = 220.0
		var b_rect := Rect2(174, banner_y, 292, 38)
		var b_color := wheel.last_banner_color
		draw_rect(b_rect, Color(UITheme.OUTLINE, alpha * 0.96))
		draw_rect(b_rect.grow(-1), Color(UITheme.PANEL, alpha * 0.95))
		draw_rect(b_rect.grow(-1), Color(b_color, alpha * 0.92), false, 1.0)
		draw_rect(Rect2(176, banner_y + 2, 4, 34), Color(b_color, alpha))
		var ch = run.catalog.characters.get(wheel.last_banner_hero)
		if ch != null and ch.portrait != null:
			draw_rect(Rect2(183, banner_y + 2, 34, 34), Color(UITheme.OUTLINE, alpha))
			draw_texture_rect(ch.portrait, Rect2(184, banner_y + 3, 32, 32), false, Color(1, 1, 1, alpha))
		var hero_name: String = String(ch.display_name).to_upper() if ch != null else String(wheel.last_banner_hero).to_upper()
		var headline := "%s  ·  %s" % [hero_name, wheel.last_banner_title]
		var head_size: int = 12 if bold.get_string_size(headline, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > 234.0 else 13
		draw_string(bold, Vector2(224, banner_y + 16), headline, HORIZONTAL_ALIGNMENT_LEFT, 238.0, head_size, Color(b_color, alpha))
		if not wheel.last_banner_sub.is_empty():
			draw_string(font, Vector2(224, banner_y + 30), wheel.last_banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(UITheme.LIGHT, alpha))
