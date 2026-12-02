extends Control

# Presentation-only 1:1 native pixel overlay on 640x360:
# 1. Off-screen directional pointers (Rescue Zone, Astral Relics/Orbs, Boss)
# 2. Non-blocking milestone banners (Corruption tiers, Boss arrival, Rescue start)
# 3. Focus-lost pause badge when the window is unfocused during live combat
const VIEW_SIZE := Vector2(640, 360)
const SAFE_RECT := Rect2(18, 58, 604, 218)
const ASTRAL_AVOID := Rect2(6, 53, 124, 92)
const BANNER_RECT := Rect2(184, 204, 272, 28)
const BANNER_LIFETIME := 110

var run
var last_tick: int = -1
var last_tier: int = 0
var boss_announced: bool = false
var rescue_announced: bool = false
var banner_text: String = ""
var banner_sub: String = ""
var banner_color: Color = UITheme.GOLD
var banner_born: int = -300
var pointer_records: Array[Dictionary] = []

func _ready() -> void:
	name = "CombatOverlayHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func bind_run(expedition) -> void:
	run = expedition
	last_tick = -1
	last_tier = _tier_for(run.corruption.value) if run != null and run.corruption != null else 0
	boss_announced = run != null and run.boss_actor != null
	rescue_announced = run != null and run.rescue != null and run.rescue.state == "defending"
	banner_text = ""
	banner_sub = ""
	banner_born = -300
	pointer_records.clear()
	if run != null:
		run.state_changed.connect(_on_state_changed)
		run.pause.changed.connect(func(_s): queue_redraw())
	queue_redraw()

static func _tier_for(value: int) -> int:
	if value >= 100: return 100
	if value >= 75: return 75
	if value >= 50: return 50
	if value >= 25: return 25
	return 0

func push_banner(headline: String, subtitle: String, tint: Color, tick: int) -> void:
	banner_text = headline
	banner_sub = subtitle
	banner_color = tint
	banner_born = tick
	queue_redraw()

func _on_state_changed() -> void:
	if not is_instance_valid(run) or run.phase != "active": return
	var tick: int = run.clock.tick
	if not boss_announced and run.boss_actor != null:
		boss_announced = true
		push_banner("TIDEBOUND HIEROPHANT", "Boss has surfaced  ·  Defeat it to clear", Color("f4baac"), tick)
	var tier: int = _tier_for(run.corruption.value)
	if tier > last_tier:
		last_tier = tier
		match tier:
			25: push_banner("ABYSS CORRUPTION  25", "XP +10%  ·  Future waves +10%", UITheme.VIOLET, tick)
			50: push_banner("ABYSS CORRUPTION  50", "XP +20%  ·  Astral Overdrive & Broodmothers", UITheme.VIOLET, tick)
			75: push_banner("ABYSS CORRUPTION  75", "XP +30%  ·  Future enemies +15% DMG", UITheme.VIOLET, tick)
			100: push_banner("ABYSS CORRUPTION  100", "XP +40%  ·  Max waves & extra Boss eruption", Color("e09ef5"), tick)
	if not rescue_announced and run.rescue != null and run.rescue.state == "defending":
		rescue_announced = true
		push_banner("SERA RESCUE  ·  HOLD CIRCLE", "Stay inside the mint ring for 30s", Color("a9e8d2"), tick)

func compute_pointers() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if not is_instance_valid(run) or run.phase != "active" or run.camera == null:
		return results
	var cam_center: Vector2 = run.camera.position
	# 1. Active Rescue Zone
	if run.rescue != null and run.rescue.state == "defending" and is_instance_valid(run.rescue_zone):
		_maybe_append_pointer(results, run.rescue_zone.position, cam_center, "R", Color("a9e8d2"), &"rescue")
	# 2. Living Boss
	if is_instance_valid(run.boss_actor) and not run.boss_actor.health.dead:
		_maybe_append_pointer(results, run.boss_actor.position, cam_center, "B", Color("f08b9b"), &"boss")
	# 3. Dropped Astral Pickups (Relics, Magnet Orbs, Elixirs)
	if is_instance_valid(run.pickups):
		var shown: int = 0
		for item in run.pickups.get_children():
			if shown >= 4: break
			if item is AstralPickup and not item.collected:
				var glyph := "★"
				var tint: Color = item.accent if item.accent is Color else UITheme.GOLD_BRIGHT
				if item.kind == &"magnet":
					glyph = "M"
					tint = Color("7ed4e6")
				elif item.kind == &"elixir":
					glyph = "+"
					tint = Color("a9e8d2")
				if _maybe_append_pointer(results, item.position, cam_center, glyph, tint, &"pickup"):
					shown += 1
	return results

func _maybe_append_pointer(out: Array[Dictionary], world_pos: Vector2, cam_center: Vector2, badge: String, tint: Color, kind: StringName) -> bool:
	var screen_pos: Vector2 = (world_pos - cam_center) + VIEW_SIZE * 0.5
	if Rect2(Vector2(10, 10), VIEW_SIZE - Vector2(20, 20)).has_point(screen_pos):
		return false
	var dir: Vector2 = (screen_pos - VIEW_SIZE * 0.5).normalized()
	if dir.length_squared() < 0.001: dir = Vector2.RIGHT
	var half := SAFE_RECT.size * 0.5
	var center := SAFE_RECT.get_center()
	var tx: float = half.x / maxf(0.001, absf(dir.x))
	var ty: float = half.y / maxf(0.001, absf(dir.y))
	var clamped: Vector2 = (center + dir * minf(tx, ty)).round()
	# Keep clear of the top-left Astral Wheel HUD when active.
	if run.astral_wheel != null and run.astral_wheel.enabled and ASTRAL_AVOID.has_point(clamped):
		if absf(dir.x) > absf(dir.y):
			clamped.y = ASTRAL_AVOID.end.y + 8.0
		else:
			clamped.x = ASTRAL_AVOID.end.x + 8.0
	clamped.x = clampf(clamped.x, SAFE_RECT.position.x, SAFE_RECT.end.x)
	clamped.y = clampf(clamped.y, SAFE_RECT.position.y, SAFE_RECT.end.y)
	out.append({"pos": clamped, "dir": dir, "badge": badge, "color": tint, "kind": kind})
	return true

func _only_focus_paused() -> bool:
	if not is_instance_valid(run) or run.phase != "active": return false
	if DisplayServer.get_name() == "headless": return false
	var snap: Dictionary = run.pause.snapshot()
	if snap.is_empty(): return false
	var has_focus := false
	for token in snap.values():
		if String(token.get("reason", "")) == "focus":
			has_focus = true
		else:
			return false
	return has_focus

func _process(_delta: float) -> void:
	if not is_instance_valid(run): return
	if run.clock.tick != last_tick:
		last_tick = run.clock.tick
		if not banner_text.is_empty() and last_tick - banner_born >= BANNER_LIFETIME:
			banner_text = ""
			banner_sub = ""
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(run) or run.phase != "active": return
	var font := UITheme.body_font()
	var bold := UITheme.body_bold_font()
	var tick: int = run.clock.tick

	# --- 1. Off-Screen Edge Pointers ---
	if UserSettings.flag("show_offscreen_pointers", true):
		pointer_records = compute_pointers()
		for ptr in pointer_records:
			_draw_pointer(ptr.pos, ptr.dir, ptr.badge, ptr.color, bold, tick)
	else:
		pointer_records.clear()

	# --- 2. Non-Blocking Milestone Banner ---
	if UserSettings.flag("show_milestone_banners", true) and not banner_text.is_empty():
		var age: int = tick - banner_born
		if age >= 0 and age < BANNER_LIFETIME:
			var fade_in: float = clampf(float(age) / 8.0, 0.0, 1.0)
			var fade_out: float = clampf(float(BANNER_LIFETIME - age) / 24.0, 0.0, 1.0)
			var alpha: float = minf(fade_in, fade_out)
			draw_rect(BANNER_RECT, Color(UITheme.OUTLINE, alpha * 0.96))
			draw_rect(BANNER_RECT.grow(-1), Color(UITheme.PANEL, alpha * 0.94))
			draw_rect(BANNER_RECT.grow(-1), Color(banner_color, alpha * 0.90), false, 1.0)
			draw_rect(Rect2(BANNER_RECT.position.x + 2, BANNER_RECT.position.y + 2, 3, BANNER_RECT.size.y - 4), Color(banner_color, alpha))
			var hw: float = bold.get_string_size(banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(bold, Vector2(floorf(320.0 - hw * 0.5), BANNER_RECT.position.y + 12.0), banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(banner_color, alpha))
			if not banner_sub.is_empty():
				var sw: float = font.get_string_size(banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
				draw_string(font, Vector2(floorf(320.0 - sw * 0.5), BANNER_RECT.position.y + 23.0), banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(UITheme.LIGHT, alpha))

	# --- 3. Focus-Lost Pause Indicator ---
	if _only_focus_paused():
		var pill := Rect2(180, 174, 280, 26)
		draw_rect(pill, UITheme.OUTLINE)
		draw_rect(pill.grow(-1), UITheme.PANEL)
		draw_rect(pill.grow(-1), UITheme.GOLD, false, 1.0)
		var msg := "PAUSED  ·  CLICK WINDOW TO RESUME"
		var mw: float = bold.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(bold, Vector2(floorf(320.0 - mw * 0.5), pill.position.y + 17.0), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.GOLD_BRIGHT)

func _draw_pointer(pos: Vector2, dir: Vector2, badge: String, tint: Color, bold: Font, tick: int) -> void:
	var pulse: float = 0.0 if (tick / 14) % 2 == 0 else 1.0
	var p: Vector2 = (pos + dir * pulse).round()
	var side: Vector2 = dir.orthogonal()
	var tip: Vector2 = (p + dir * 7.0).round()
	var wing_a: Vector2 = (p - dir * 3.0 + side * 5.0).round()
	var wing_b: Vector2 = (p - dir * 3.0 - side * 5.0).round()
	var ink := UITheme.OUTLINE
	# Dark outline box behind badge + crisp directional pixel chevron.
	draw_colored_polygon(PackedVector2Array([tip + dir, wing_a + side, wing_b - side]), ink)
	draw_colored_polygon(PackedVector2Array([tip, wing_a, wing_b]), tint)
	var box_center: Vector2 = (p - dir * 8.0).round()
	var box := Rect2(box_center.x - 6, box_center.y - 6, 12, 12)
	draw_rect(box, ink)
	draw_rect(box.grow(-1), UITheme.PANEL)
	draw_rect(box.grow(-1), tint, false, 1.0)
	var bw: float = bold.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(bold, Vector2(floorf(box_center.x - bw * 0.5), box_center.y + 3.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, tint)
