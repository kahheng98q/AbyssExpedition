extends Control

# Presentation-only 1:1 native pixel HUD dock for the Space Combat Dash + 4 Active Skill slots.
# Positioned at x=12..196, y=310..334 (below BuildRack y=285..307, above help line y=338,
# clear of Astral Wheel y=55..121 and Corruption panel x=452..632).
const DOCK_ORIGIN := Vector2(12, 310)
const DASH_SIZE := Vector2(40, 24)
const SLOT_SIZE := Vector2(28, 24)
const SLOT_GAP := 4

var run
var last_tick: int = -1

func _ready() -> void:
	name = "SkillDockHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func dock_rect() -> Rect2:
	return Rect2(DOCK_ORIGIN, Vector2(DASH_SIZE.x + 6 + 4 * (SLOT_SIZE.x + SLOT_GAP), DASH_SIZE.y))

func bind_run(expedition) -> void:
	run = expedition
	last_tick = -1
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(run): return
	if run.clock.tick != last_tick:
		last_tick = run.clock.tick
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(run) or run.hero == null: return
	var tick: int = run.clock.tick
	var font := UITheme.body_font()
	var bold := UITheme.body_bold_font()
	# --- 1. Manual SPACE Combat Dash Tile ---
	var dash_rect := Rect2(DOCK_ORIGIN, DASH_SIZE)
	var dash_cd: float = run.dash.cooldown_fraction(tick) if run.dash != null else 0.0
	var dash_ready: bool = dash_cd <= 0.0
	var dash_border: Color = UITheme.GOLD_BRIGHT if dash_ready else Color("3d5662")
	draw_rect(dash_rect, UITheme.OUTLINE)
	draw_rect(dash_rect.grow(-1), UITheme.PANEL)
	draw_rect(dash_rect.grow(-1), dash_border, false, 1.0)
	# Class dash 16x16 icon on left + "SPC" keycap badge on right.
	var dash_idx: int = 0
	var policy: StringName = run.hero.profession.dash_policy
	if policy in [&"evasive_vault", &"sniper_vault", &"star_vault"]: dash_idx = 1
	elif policy in [&"phase_blink", &"prism_blink", &"rift_blink"]: dash_idx = 2
	ProgressionStyle.draw_dash_icon_16(self, dash_idx, DOCK_ORIGIN + Vector2(3, 4), run.hero.profession.visual_set.palette)
	draw_string(bold, DOCK_ORIGIN + Vector2(21, 14), "SPC", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UITheme.GOLD_BRIGHT if dash_ready else UITheme.MUTED)
	if dash_cd > 0.0:
		var fill_h: float = ceilf((DASH_SIZE.y - 2.0) * dash_cd)
		draw_rect(Rect2(DOCK_ORIGIN.x + 1, DOCK_ORIGIN.y + DASH_SIZE.y - 1 - fill_h, DASH_SIZE.x - 2, fill_h), Color("070f17", 0.72))
		var secs: float = maxf(0.1, float(run.dash.cooldown_until - tick) / 60.0)
		var txt := "%.1f" % secs
		draw_string(font, DOCK_ORIGIN + Vector2(21, 21), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UITheme.LIGHT)
	else:
		draw_string(font, DOCK_ORIGIN + Vector2(21, 21), "RDY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("a9e8d2"))

	# --- 2. Four Auto-Cast Active Skill Slots ---
	var start_x: float = DOCK_ORIGIN.x + DASH_SIZE.x + 6.0
	var equipped: Array[StringName] = run.progression.equipped_skills
	for i in range(RunProgression.MAX_ACTIVE_SKILLS):
		var sx: float = start_x + float(i) * (SLOT_SIZE.x + SLOT_GAP)
		var rect := Rect2(Vector2(sx, DOCK_ORIGIN.y), SLOT_SIZE)
		draw_rect(rect, UITheme.OUTLINE)
		if i >= equipped.size():
			draw_rect(rect.grow(-1), Color("0d1720"))
			draw_rect(rect.grow(-1), Color("283b46"), false, 1.0)
			draw_string(font, Vector2(sx + 11, DOCK_ORIGIN.y + 15), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("3c5460"))
			continue
		var skill_id: StringName = equipped[i]
		var rank: int = run.progression.skill_rank(skill_id)
		var mastery: bool = rank >= 5
		var accent: Color = ProgressionStyle.tint(skill_id)
		draw_rect(rect.grow(-1), UITheme.PANEL)
		draw_rect(rect.grow(-1), UITheme.GOLD_BRIGHT if mastery else accent.darkened(0.2), false, 1.0)
		draw_rect(Rect2(sx + 2, DOCK_ORIGIN.y + 2, SLOT_SIZE.x - 4, 1), accent)
		ProgressionStyle.draw_icon_16(self, skill_id, Vector2(sx + 3, DOCK_ORIGIN.y + 4), accent)
		var cd_frac: float = run.active_skills.cooldown_fraction(skill_id, tick) if run.active_skills != null else 0.0
		if cd_frac > 0.0:
			var cd_h: float = ceilf((SLOT_SIZE.y - 4.0) * cd_frac)
			draw_rect(Rect2(sx + 2, DOCK_ORIGIN.y + SLOT_SIZE.y - 2 - cd_h, SLOT_SIZE.x - 4, cd_h), Color("070f17", 0.68))
		var badge: String = "M" if mastery else str(rank)
		var badge_col: Color = UITheme.GOLD_BRIGHT if mastery else ProgressionStyle.TEXT
		draw_string(bold, Vector2(sx + 20, DOCK_ORIGIN.y + 21), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UITheme.OUTLINE)
		draw_string(bold, Vector2(sx + 19, DOCK_ORIGIN.y + 20), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, badge_col)
