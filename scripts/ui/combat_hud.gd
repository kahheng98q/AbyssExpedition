extends Control

const INK = Color("0b1420")
const MINT = Color("a9e8d2")
const GOLD = Color("e9ce95")
const MUTED = Color("899da9")
var run
var promotion_button: Button
var values: Label
var hero_label: Label
var xp_title: Label
var health_bar: ProgressBar
var xp_bar: ProgressBar
var xp_label: Label
var clock_label: Label
var goal_label: Label
var seed_label: Label
var boss_label: Label
var boss_bar: ProgressBar
var party_label: Label
var rescue_label: Label
var corruption_label: Label
var corruption_detail: Label
var corruption_bar: ProgressBar
var health_trail: ProgressBar
var trail_value: float = -1
var previous_tick: int = -1
var build_rack: Control
var astral_hud: Control
var skill_dock: Control
var overlay_hud: Control
var hp_panel_style: StyleBoxTexture
var last_hero_hurt_until: int = -1
var hurt_pulse_until: int = -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.make_game_theme()
	hp_panel_style = panel(Rect2(8, 7, 206, 44))
	panel(Rect2(252, 5, 136, 44))
	panel(Rect2(430, 7, 202, 44))
	hero_label = label_at(Vector2(16, 9), 11, MINT)
	values = label_at(Vector2(16, 22), 10, Color("dce9e3"))
	health_trail = bar(Vector2(16, 36), Vector2(190, 9), Color("d39a67"))
	health_bar = bar(Vector2(16, 36), Vector2(190, 9), MINT)
	var empty = StyleBoxEmpty.new()
	health_bar.add_theme_stylebox_override("background", empty)
	xp_title = label_at(Vector2(438, 9), 11, Color("a7ccee"))
	xp_label = label_at(Vector2(438, 22), 10, Color("dce9e3"))
	xp_bar = bar(Vector2(438, 36), Vector2(186, 9), Color("75a9d0"))
	clock_label = label_at(Vector2(252, 4), 20, GOLD, 136)
	clock_label.add_theme_font_override("font", UITheme.body_bold_font())
	clock_label.add_theme_constant_override("outline_size", 2)
	clock_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	goal_label = label_at(Vector2(252, 32), 9, MUTED, 136)
	panel(Rect2(452, 284, 180, 66))
	corruption_label = label_at(Vector2(461, 289), 10, Color("c6a6e8"))
	corruption_bar = bar(Vector2(461, 307), Vector2(162, 7), Color("a780ce"))
	corruption_detail = label_at(Vector2(461, 317), 9, MUTED)
	seed_label = label_at(Vector2(461, 332), 9, MUTED)
	party_label = label_at(Vector2(12, 310), 10, MINT)
	rescue_label = label_at(Vector2(100, 263), 11, GOLD, 440)
	var help = label_at(Vector2(12, 338), 10, MUTED)
	help.text = "WASD move   /   Space dash   /   Auto skills   /   Esc pause"
	boss_label = label_at(Vector2(170, 58), 16, Color("f4baac"), 300)
	UITheme.style_title(boss_label, 16, Color("f4baac"))
	boss_bar = bar(Vector2(200, 80), Vector2(240, 8), Color("c76b79"))
	boss_bar.hide()
	promotion_button = Button.new()
	promotion_button.name = "RunPromotion"
	promotion_button.position = Vector2(242, 92)
	promotion_button.size = Vector2(156, 26)
	promotion_button.add_theme_font_size_override("font_size", 11)
	promotion_button.text = "Promotion / RUN Lv15"
	UITheme.apply_primary_button(promotion_button)
	promotion_button.pressed.connect(func(): run.choices.request_promotion(run))
	promotion_button.hide()
	add_child(promotion_button)
	build_rack = preload("res://scripts/ui/build_rack.gd").new()
	add_child(build_rack)
	astral_hud = preload("res://scripts/ui/astral_wheel_hud.gd").new()
	add_child(astral_hud)
	skill_dock = preload("res://scripts/ui/skill_dock_hud.gd").new()
	add_child(skill_dock)
	overlay_hud = preload("res://scripts/ui/combat_overlay_hud.gd").new()
	add_child(overlay_hud)

func panel(rect: Rect2) -> StyleBoxTexture:
	var box = Panel.new()
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = UITheme.panel_box("surface", 0, 0)
	box.add_theme_stylebox_override("panel", style)
	add_child(box)
	return style

func label_at(at: Vector2, size_value: int, tint: Color, width: float = 0) -> Label:
	var item = Label.new()
	item.position = at
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_label(item, size_value, tint)
	if width > 0:
		item.size.x = width
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(item)
	return item

func bar(at: Vector2, dimensions: Vector2, tint: Color) -> ProgressBar:
	var item = ProgressBar.new()
	item.position = at
	item.show_percentage = false
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_stylebox_override("fill", UITheme.bar_fill_box(tint))
	item.add_theme_stylebox_override("background", UITheme.bar_frame_box())
	add_child(item)
	item.size = dimensions
	return item

func bind_run(expedition) -> void:
	run = expedition
	last_hero_hurt_until = -1
	hurt_pulse_until = -1
	build_rack.bind_run(run)
	astral_hud.bind_run(run)
	skill_dock.bind_run(run)
	overlay_hud.bind_run(run)
	run.state_changed.connect(refresh)
	refresh()

func refresh() -> void:
	if run == null: return
	promotion_button.visible = run.phase == "active" and not PromotionService.eligible(run).is_empty()
	var hp: float = run.hero.health.current
	var maximum: float = run.hero.health.maximum
	hero_label.text = "%s / %s" % [run.hero.definition.display_name.to_upper(), String(run.hero.profession.id).capitalize()]
	values.text = "HP  %d / %d" % [ceili(hp), ceili(maximum)]
	# Localized hurt & low-HP pulse strictly on the HP panel; active-tick driven, zero full-screen effect.
	var hurt_until: int = run.hero.health.hurt_until
	if hurt_until > run.clock.tick and hurt_until != last_hero_hurt_until:
		last_hero_hurt_until = hurt_until
		hurt_pulse_until = run.clock.tick + 14
	var pulse: float = clampf((hurt_pulse_until - run.clock.tick) / 14.0, 0.0, 1.0)
	var hp_ratio: float = hp / maxf(1.0, maximum)
	var low_hp_pulse: float = 0.0
	if hp > 0.0 and hp_ratio <= 0.30:
		low_hp_pulse = 0.28 + 0.24 * (0.5 + 0.5 * sin(float(run.clock.tick) * 0.22))
	var panel_alert: float = maxf(pulse * 0.85, low_hp_pulse)
	hp_panel_style.modulate_color = Color.WHITE.lerp(Color("ff9387"), panel_alert)
	values.add_theme_color_override("font_color", Color("dce9e3").lerp(Color("ff9387"), panel_alert))
	health_bar.max_value = maximum
	health_bar.value = hp
	# An active-tick-only damage trail; it cannot animate through a pause.
	if trail_value < 0 or hp > trail_value: trail_value = hp
	if previous_tick >= 0:
		trail_value = move_toward(trail_value, hp, maxf(0, run.clock.tick - previous_tick) * maximum / 90.0)
	previous_tick = run.clock.tick
	health_trail.max_value = maximum
	health_trail.value = trail_value
	xp_title.text = "RUN LEVEL %d" % run.progression.level
	xp_label.text = "XP  %d / %d" % [run.progression.xp, run.progression.level * 100]
	xp_bar.max_value = run.progression.level * 100
	xp_bar.value = run.progression.xp
	clock_label.text = run.clock.display_time()
	var next_event: int = 120 if run.clock.tick < 7200 else (240 if run.clock.tick < 14400 else (360 if run.clock.tick < 21600 else 540))
	var remaining: int = maxi(0, next_event - run.clock.tick / 60)
	goal_label.text = "%s IN %02d:%02d" % ["EVENT" if next_event < 540 else "BOSS", remaining / 60, remaining % 60]
	if run.clock.tick >= 32400: goal_label.text = "DEFEAT THE HIEROPHANT"
	var m = run.corruption.modifiers()
	corruption_bar.value = run.corruption.value
	corruption_label.text = "ABYSS %d   /   C details" % run.corruption.value
	corruption_detail.text = "XP +%d%%  WAVE +%d%%  DMG +%d%%" % [roundi((m.xp - 1) * 100), roundi((m.count - 1) * 100), roundi((m.damage - 1) * 100)]
	seed_label.text = "COINS %d   /   SEED %d" % [run.coins, run.snapshot.seed_value]
	var followers: PackedStringArray = []
	for member in run.party.slice(1):
		followers.append("%s  %s" % [member.definition.display_name, "DOWNED" if member.health.dead else "%d/%d" % [ceili(member.health.current), ceili(member.health.maximum)]])
	party_label.text = "  /  ".join(followers)
	match run.rescue.state:
		"defending": rescue_label.text = "RESCUE  /  HOLD THE CIRCLE  %.1f / 30s" % (run.rescue.elapsed / 60.0)
		"succeeded": rescue_label.text = "RESCUED  /  %s saved after victory or defeat" % ("1 ticket" if run.rescue.owned_at_start else "Sera")
		"failed": rescue_label.text = "RESCUE LOST  /  Try again next expedition"
		"declined": rescue_label.text = "Rescue declined / Available next expedition"
		_: rescue_label.text = ""
	if run.boss_actor != null:
		boss_label.text = "Tidebound Hierophant"
		boss_bar.show()
		boss_bar.max_value = run.boss_actor.health.maximum
		boss_bar.value = run.boss_actor.health.current
	elif run.clock.tick >= 32400:
		boss_label.text = "The Hierophant Approaches"
