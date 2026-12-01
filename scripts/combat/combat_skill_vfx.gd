extends Node2D

# Presentation-only 1:1 native pixel VFX renderer for Active Skills & Combat Dash.
# Strictly driven by run.clock.tick (freezes on pause), zero screen shake/flash,
# and semantic-color-locked (never uses enemy telegraph red).
const INK := Color("0b1420")

var run
var last_tick: int = -1

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4

func bind_run(owner) -> void:
	run = owner
	last_tick = -1
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(run): return
	if run.clock.tick != last_tick:
		last_tick = run.clock.tick
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(run) or run.phase != "active": return
	var tick: int = run.clock.tick
	if run.active_skills != null:
		_draw_pyres(run.active_skills, tick)
		_draw_pending_meteors(run.active_skills, tick)
		_draw_novas(run.active_skills, tick)
		_draw_orbit_blades(run.active_skills, tick)
		_draw_glaives(run.active_skills, tick)
		_draw_lightning(run.active_skills, tick)
		_draw_bursts(run.active_skills.active_bursts, tick)
	if run.dash != null:
		_draw_dash_afterimages(run.dash, tick)
		_draw_bursts(run.dash.bursts, tick)

func _draw_pyres(skills: ActiveSkillExecutor, tick: int) -> void:
	for pyre in skills.active_pyres:
		var pos: Vector2 = (pyre.position as Vector2).round()
		var r: float = float(pyre.radius)
		var starfire: bool = pyre.get("style", &"pyre") == &"starfire"
		var rem: float = clampf(float(int(pyre.expires) - tick) / 30.0, 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(float(tick) * 0.25 + pos.x * 0.1)
		var fill_col: Color = Color("f0d48a", 0.14 * rem) if starfire else Color("e6a04c", 0.16 * rem)
		var ring_col: Color = Color("fff2c2", (0.65 + 0.25 * pulse) * rem) if starfire else Color("f0b36b", (0.68 + 0.25 * pulse) * rem)
		draw_circle(pos, r, fill_col)
		draw_arc(pos, r, 0.0, TAU, 24, Color(INK, 0.65 * rem), 3.0)
		draw_arc(pos, r, 0.0, TAU, 24, ring_col, 1.5)
		draw_arc(pos, r * 0.55, 0.0, TAU, 16, Color(ring_col, 0.45 * rem), 1.0)
		# Rising ember flecks (deterministic from tick + position).
		for i in range(5):
			var phase := fmod(float(tick) * 0.08 + float(i) * 1.37 + pos.y * 0.05, 1.0)
			var ang := float(i) * TAU / 5.0 + float(tick) * 0.03
			var pt := (pos + Vector2.from_angle(ang) * (r * 0.68) + Vector2(0, -phase * 10.0)).round()
			draw_rect(Rect2(pt, Vector2(2, 2)), Color(ring_col, (1.0 - phase) * rem))

func _draw_pending_meteors(skills: ActiveSkillExecutor, tick: int) -> void:
	for meteor in skills.pending_meteors:
		var pos: Vector2 = (meteor.position as Vector2).round()
		var r: float = float(meteor.radius)
		var total: float = maxf(1.0, float(int(meteor.due) - int(meteor.born)))
		var p: float = clampf(float(tick - int(meteor.born)) / total, 0.0, 1.0)
		var gold := Color("f0d48a")
		var indigo := Color("7d8ce0")
		# Friendly converging gold/indigo celestial sigil (clearly distinct from red enemy telegraph).
		draw_circle(pos, r * p, Color(gold, 0.12 + 0.12 * p))
		draw_arc(pos, r, 0.0, TAU, 24, Color(INK, 0.7), 3.0)
		draw_arc(pos, r, 0.0, TAU, 24, Color(gold, 0.85), 1.5)
		var inner_r: float = maxf(4.0, r * (1.0 - p * 0.75))
		draw_arc(pos, inner_r, 0.0, TAU, 16, Color(indigo, 0.9), 1.5)
		# Descending pixel comet in final 55% of telegraph.
		if p > 0.35:
			var fall_t: float = clampf((p - 0.35) / 0.65, 0.0, 1.0)
			var sky_from := pos + Vector2(56.0, -112.0)
			var comet := sky_from.lerp(pos, fall_t).round()
			var tail := sky_from.lerp(pos, maxf(0.0, fall_t - 0.28)).round()
			draw_line(tail, comet, Color(INK, 0.8), 6.0)
			draw_line(tail, comet, indigo, 4.0)
			draw_line(tail.lerp(comet, 0.4), comet, gold, 2.5)
			draw_rect(Rect2(comet - Vector2(3, 3), Vector2(6, 6)), INK)
			draw_rect(Rect2(comet - Vector2(2, 2), Vector2(4, 4)), Color("fff4cc"))

func _draw_novas(skills: ActiveSkillExecutor, tick: int) -> void:
	for nova in skills.active_novas:
		var pos: Vector2 = (nova.position as Vector2).round()
		var total: float = maxf(1.0, float(int(nova.expires) - int(nova.born)))
		var p: float = clampf(float(tick - int(nova.born)) / total, 0.0, 1.0)
		var r: float = float(nova.radius) * (0.25 + 0.75 * (1.0 - pow(1.0 - p, 2.0)))
		var alpha: float = clampf(1.0 - p, 0.0, 1.0)
		var col: Color = nova.color
		draw_circle(pos, r, Color(col, 0.16 * alpha))
		draw_arc(pos, r, 0.0, TAU, 28, Color(INK, 0.75 * alpha), 4.0)
		draw_arc(pos, r, 0.0, TAU, 28, Color(col, 0.95 * alpha), 2.0)
		for i in range(8):
			var ang := TAU * float(i) / 8.0
			var pt := (pos + Vector2.from_angle(ang) * r).round()
			draw_rect(Rect2(pt - Vector2(2, 2), Vector2(4, 4)), Color("ecfaff", alpha))

func _draw_orbit_blades(skills: ActiveSkillExecutor, tick: int) -> void:
	if skills.orbit_blades.is_empty(): return
	if tick < skills.orbit_surge_until and run.hero != null:
		var hero_pos: Vector2 = run.hero.position.round()
		var sr: float = skills.orbit_blades[0].position.distance_to(run.hero.position)
		draw_arc(hero_pos, sr, 0.0, TAU, 32, Color("f3dc9e", 0.35), 1.5)
	for blade in skills.orbit_blades:
		var pos: Vector2 = (blade.position as Vector2).round()
		var ang: float = float(blade.angle)
		var dir := Vector2.from_angle(ang)
		var perp := dir.orthogonal()
		var tip := (pos + dir * 9.0).round()
		var tail := (pos - dir * 6.0).round()
		var lwing := (pos + perp * 3.5).round()
		var rwing := (pos - perp * 3.5).round()
		var pts := PackedVector2Array([tip, lwing, tail, rwing])
		var surging: bool = bool(blade.surging)
		var outer := Color("f3dc9e") if surging else Color("9bb6c9")
		var inner := Color("fff8dc") if surging else Color("eef7fb")
		draw_polyline(PackedVector2Array([tip, lwing, tail, rwing, tip]), INK, 3.0)
		draw_colored_polygon(pts, outer)
		draw_line((pos - dir * 3.0).round(), (pos + dir * 7.0).round(), inner, 1.5)

func _draw_glaives(skills: ActiveSkillExecutor, _tick: int) -> void:
	for glaive in skills.active_glaives:
		var pos: Vector2 = (glaive.position as Vector2).round()
		var ang: float = float(glaive.angle)
		var hover: bool = String(glaive.phase) == "hover"
		var col := Color("f3dc9e") if hover else Color("75d6cb")
		var hi := Color("fff8dc") if hover else Color("e4fbf7")
		draw_arc(pos, 10.0, 0.0, TAU, 16, Color(INK, 0.8), 3.0)
		draw_arc(pos, 10.0, 0.0, TAU, 16, col, 1.5)
		for i in range(4):
			var a := ang + TAU * float(i) / 4.0
			var p1 := (pos + Vector2.from_angle(a) * 4.0).round()
			var p2 := (pos + Vector2.from_angle(a + 0.35) * 12.0).round()
			draw_line(p1, p2, INK, 4.0)
			draw_line(p1, p2, col, 2.0)
			draw_line(p1, p1.lerp(p2, 0.7), hi, 1.0)
		draw_rect(Rect2(pos - Vector2(2, 2), Vector2(4, 4)), hi)

func _draw_lightning(skills: ActiveSkillExecutor, tick: int) -> void:
	for arc in skills.active_lightning_arcs:
		var pts: PackedVector2Array = arc.points
		if pts.size() < 2: continue
		var total: float = maxf(1.0, float(int(arc.expires) - int(arc.born)))
		var alpha: float = clampf(float(int(arc.expires) - tick) / total, 0.0, 1.0)
		var bolt_col := Color("b8e4ff", alpha)
		var core_col := Color("ffffff", alpha)
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var perp := (b - a).normalized().orthogonal()
			var zig := 1.0 if ((i + tick / 2) % 2 == 0) else -1.0
			var m1 := a.lerp(b, 0.33) + perp * (5.0 * zig)
			var m2 := a.lerp(b, 0.66) - perp * (5.0 * zig)
			var seg := PackedVector2Array([a.round(), m1.round(), m2.round(), b.round()])
			draw_polyline(seg, Color(INK, alpha * 0.75), 4.0)
			draw_polyline(seg, bolt_col, 2.0)
			draw_polyline(seg, core_col, 1.0)

func _draw_bursts(list: Array, tick: int) -> void:
	for burst in list:
		var pos: Vector2 = (burst.position as Vector2).round()
		var total: float = maxf(1.0, float(int(burst.expires) - int(burst.born)))
		var p: float = clampf(float(tick - int(burst.born)) / total, 0.0, 1.0)
		var alpha: float = 1.0 - p
		var r: float = float(burst.radius) * (0.35 + 0.65 * p)
		var col: Color = burst.color
		draw_circle(pos, r, Color(col, 0.18 * alpha))
		draw_arc(pos, r, 0.0, TAU, 20, Color(INK, 0.7 * alpha), 3.0)
		draw_arc(pos, r, 0.0, TAU, 20, Color(col, 0.95 * alpha), 1.5)

func _draw_dash_afterimages(dash: DashExecutor, tick: int) -> void:
	for ghost in dash.afterimages:
		var pos: Vector2 = (ghost.position as Vector2).round()
		var total: float = maxf(1.0, float(int(ghost.expires) - int(ghost.born)))
		var alpha: float = clampf(float(int(ghost.expires) - tick) / total, 0.0, 1.0) * 0.55
		var col: Color = ghost.color
		# Crisp pixel silhouette afterimage (centered above foot anchor).
		var body := Rect2(pos + Vector2(-7, -26), Vector2(14, 24))
		draw_rect(body.grow(1), Color(INK, alpha * 0.7))
		draw_rect(body, Color(col, alpha))
		draw_rect(Rect2(pos + Vector2(-5, -34), Vector2(10, 8)), Color(col.lightened(0.25), alpha))
