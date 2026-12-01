class_name SwordPresentation
extends RefCounted

# Pure drawing/value helpers shared by combat and independent UI examples.
# No retained actor, run, profile, clock, random stream or damage service.
static func state_for(dead: bool, hurt: bool, attack: bool, moving: bool) -> StringName:
	if dead: return &"death"
	if hurt: return &"hurt"
	if attack: return &"attack"
	return &"move" if moving else &"idle"

static func weapon_segments(identity: StringName, state: StringName, aim: Vector2, active_tick: int, attack_age: int) -> Array:
	if state == &"death": return []
	var facing: float = -1.0 if aim.x < 0 else 1.0
	var attacking = state == &"attack"
	var stride = (1 if active_tick % 12 < 6 else -1) if state == &"move" else 0
	var hand = aim * 9 if attacking else Vector2(facing * 9, 2 + stride)
	var axis = aim.rotated(-0.65 + clampi(attack_age, 0, 11) * 0.13) if attacking else Vector2(facing * 0.35, -0.94)
	if state == &"hurt": axis = Vector2(facing * 0.6, 0.8)
	if identity == &"dual":
		var other_hand = -aim.orthogonal() * 8 if attacking else Vector2(-facing * 9, 2 - stride)
		var other_axis = axis.rotated(-0.75) if attacking else Vector2(-facing * 0.4, -0.92)
		return [[hand.round(), (hand + axis * 17).round()], [other_hand.round(), (other_hand + other_axis * 17).round()]]
	if identity == &"long":
		if not attacking and state != &"hurt": axis = Vector2(facing * 0.08, -1)
		return [[hand.round(), (hand + axis * 26).round()]]
	return [[hand.round(), (hand + axis * 17).round()]]

static func draw_pose(canvas: CanvasItem, pose: Dictionary) -> void:
	var state: StringName = pose.state
	var tint: Color = Color.WHITE if state == &"hurt" else pose.palette
	var ink = Color("09131e")
	var facing: float = -1 if pose.aim.x < 0 else 1
	if state == &"death":
		canvas.draw_line(Vector2(-8, 5), Vector2(8, 5), tint.darkened(0.25), 4)
		canvas.draw_line(Vector2(-6, 1), Vector2(5, 8), Color("d8e7df"), 1)
	else:
		var step: int = (2 if pose.active_tick % 12 < 6 else -2) if pose.moving else 0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-7, -4), Vector2(5, -4), Vector2(7, 12), Vector2(0, 9), Vector2(-8, 11)]), ink)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-5, -3), Vector2(4, -3), Vector2(5, 10), Vector2(0, 7), Vector2(-6, 9)]), tint.darkened(0.55))
		canvas.draw_rect(Rect2(-5, 7 + step, 4, 6), ink)
		canvas.draw_rect(Rect2(2, 7 - step, 4, 6), ink)
		canvas.draw_rect(Rect2(-5, 9 + step, 3, 2), Color("8796a2"))
		canvas.draw_rect(Rect2(2, 9 - step, 3, 2), Color("8796a2"))
		canvas.draw_rect(Rect2(-6, -5, 12, 13), ink)
		canvas.draw_rect(Rect2(-5, -4, 10, 10), tint.darkened(0.15))
		canvas.draw_rect(Rect2(-4, -4, 3, 8), tint.lightened(0.2))
		canvas.draw_rect(Rect2(-5, 4, 10, 2), Color("4a3d3b"))
		canvas.draw_rect(Rect2(-1, 4, 3, 2), Color("dfbd79"))
		canvas.draw_rect(Rect2(-5, -13, 10, 9), ink)
		canvas.draw_rect(Rect2(-4, -12, 8, 7), Color("e6c8a1"))
		canvas.draw_rect(Rect2(-5, -14, 10, 4), Color("8caeb8"))
		canvas.draw_rect(Rect2(facing * 2, -9, 2, 2), ink)
		for segment in weapon_segments(pose.identity, state, pose.aim, pose.active_tick, pose.attack_age):
			var axis: Vector2 = segment[0].direction_to(segment[1])
			canvas.draw_line((segment[0] - axis * 4).round(), segment[1], ink, 5)
			canvas.draw_line(segment[0], segment[1], Color("e2f3eb"), 3)
			canvas.draw_line((segment[0] + axis.orthogonal() * 4).round(), (segment[0] - axis.orthogonal() * 4).round(), Color("d5b87b"), 2)
	# Draw ownership last; blade, hurt and death do not hide the marker.
	if pose.owner_marker:
		var marker = Color("8aa9b1") if pose.is_companion else Color("f3dc9e")
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-3, -23), Vector2(3, -23), Vector2(0, -19)]), marker)

static func arc_visual(generation: int, source: int, activation: int, profession: StringName, identity: StringName, kind: StringName, hit: Dictionary, tick: int, visual_offset: Vector2 = Vector2.ZERO, is_companion: bool = false, fifth: bool = false, burn: bool = false, frost: bool = false) -> Dictionary:
	if identity not in [&"single", &"dual", &"long"]: return {}
	if not hit.origin.is_finite() or not hit.direction.is_finite() or not is_finite(hit.reach) or hit.reach < 0 or not is_finite(hit.angle): return {}
	var safe_offset: Vector2 = visual_offset if (is_finite(visual_offset.x) and is_finite(visual_offset.y)) else Vector2.ZERO
	var visual = {"generation": generation, "source_id": source, "activation_id": activation, "profession_id": profession, "identity": identity, "arc_kind": kind, "born_tick": tick, "expires_tick": tick + 10, "origin": Vector2(hit.origin), "direction": Vector2(hit.direction), "reach": float(hit.reach), "angle": float(hit.angle), "visual_offset": safe_offset, "is_companion": is_companion, "fifth": fifth, "burn": burn, "frost": frost}
	visual.make_read_only()
	return visual

static func _draw_crescent_mesh(canvas: CanvasItem, center: Vector2, r_outer: float, r_inner_base: float, max_width: float, a_from: float, a_to: float, steps: int, color: Color, power: float = 0.68) -> void:
	# Batched triangle-strip ribbon via RenderingServer: 1 draw call per band, zero ear-clipping errors.
	if steps < 2 or color.a <= 0.01: return
	var v_count: int = (steps + 1) * 2
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	pts.resize(v_count)
	cols.resize(v_count)
	idx.resize(steps * 6)
	for s in range(steps + 1):
		var u: float = s / float(steps)
		var ang: float = lerpf(a_from, a_to, u)
		var dir := Vector2.from_angle(ang)
		var taper: float = sin(pow(clampf(u, 0.0, 1.0), power) * PI)
		var width: float = maxf(0.5, max_width * taper)
		var b: int = s * 2
		pts[b] = center + dir * r_outer
		pts[b + 1] = center + dir * maxf(r_inner_base, r_outer - width)
		cols[b] = color
		cols[b + 1] = color
		if s < steps:
			var t: int = s * 6
			idx[t] = b
			idx[t + 1] = b + 2
			idx[t + 2] = b + 3
			idx[t + 3] = b
			idx[t + 4] = b + 3
			idx[t + 5] = b + 1
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, pts, cols)

static func _draw_pixel_pip(canvas: CanvasItem, at: Vector2, sz: int, fill: Color, outline: Color) -> void:
	var p := at.round()
	if outline.a > 0.05:
		canvas.draw_rect(Rect2(p.x - 1, p.y - 1, sz + 2, sz + 2), outline)
	canvas.draw_rect(Rect2(p.x, p.y, sz, sz), fill)

static func _draw_pixel_spark_diamond(canvas: CanvasItem, at: Vector2, r: int, fill: Color, outline: Color) -> void:
	var p := at.round()
	if outline.a > 0.05:
		canvas.draw_rect(Rect2(p.x - r - 1, p.y - 1, (r + 1) * 2 + 1, 3), outline)
		canvas.draw_rect(Rect2(p.x - 1, p.y - r - 1, 3, (r + 1) * 2 + 1), outline)
	canvas.draw_rect(Rect2(p.x - r, p.y, r * 2 + 1, 1), fill)
	canvas.draw_rect(Rect2(p.x, p.y - r, 1, r * 2 + 1), fill)
	if r >= 2:
		canvas.draw_rect(Rect2(p.x - 1, p.y - 1, 3, 3), fill)

static func _palette_for_arc(identity: StringName, kind: StringName, fifth: bool, tint: Color) -> Dictionary:
	var ink := Color("09131e")
	if kind == &"echo":
		return {"ink": Color("1a1630"), "body": Color("8e7dd4"), "sheen": Color("c9bef7"), "edge": Color("efeaff"), "spark": Color("d4c8ff"), "width": 9.0, "alpha_scale": 0.64}
	if kind == &"spin":
		return {"ink": ink, "body": Color("e2b95c"), "sheen": Color("fae6a8"), "edge": Color("fffbe8"), "spark": Color("f8dfa0"), "width": 13.0, "alpha_scale": 0.96}
	if identity == &"dual":
		if kind == &"secondary":
			return {"ink": ink, "body": Color("9ec9c7"), "sheen": Color("dff4ef"), "edge": Color("fff7db"), "spark": Color("f3dc9e"), "width": 9.5, "alpha_scale": 0.9}
		return {"ink": ink, "body": Color("e6be63"), "sheen": Color("fae9b4"), "edge": Color("fffbe6"), "spark": Color("f8dfa0"), "width": 11.5, "alpha_scale": 0.96}
	if identity == &"long":
		if fifth:
			return {"ink": ink, "body": Color("8f63d6"), "sheen": Color("d2b5fa"), "edge": Color("ffffff"), "spark": Color("dfc8fa"), "width": 15.0, "alpha_scale": 1.0}
		return {"ink": ink, "body": Color("655887"), "sheen": Color("b388eb"), "edge": Color("f0e6ff"), "spark": Color("cfb5f5"), "width": 12.5, "alpha_scale": 0.96}
	# Base single swordsman: coastal steel-teal with crisp ivory leading razor edge.
	var body := tint.lerp(Color("6ab8c2"), 0.45)
	return {"ink": ink, "body": body, "sheen": Color("c7ebe6"), "edge": Color("fff8e2"), "spark": Color("f2e6c9"), "width": 11.0, "alpha_scale": 0.95}

static func _draw_crescent_band(canvas: CanvasItem, offset: Vector2, reach: float, a_tail: float, a_lead: float, max_width: float, pal: Dictionary, age: int, fade: float, alpha_mult: float) -> void:
	var span: float = absf(a_lead - a_tail)
	var steps: int = clampi(int(span * 14.0), 10, 24)
	var width_scale: float = 1.0 if age <= 3 else clampf(1.0 - (age - 3) * 0.14, 0.28, 1.0)
	# Cap width against arc sagitta so every crescent remains a sleek hollow curve, never a fat spindle.
	var sagitta: float = reach * (1.0 - cos(minf(PI * 0.48, span * 0.5)))
	var w: float = minf(max_width * width_scale, maxf(5.0, sagitta * 0.72))
	var a: float = clampf(fade * float(pal.alpha_scale) * alpha_mult, 0.0, 1.0)
	if a <= 0.04: return
	# 1. Crisp dark-navy ink border so the slash separates cleanly from stone & enemies.
	var ink_a: float = clampf(a * 0.92, 0.0, 0.95)
	if age <= 6:
		_draw_crescent_mesh(canvas, offset, reach + 1.5, 4.0, w + 3.0, a_tail, a_lead, steps, Color(pal.ink, ink_a))
	# 2. Main colored crescent body.
	_draw_crescent_mesh(canvas, offset, reach, 5.0, w, a_tail, a_lead, steps, Color(pal.body, a * 0.94))
	# 3. Inner-outer bright sheen covering the forward 74% of the sweep.
	if age <= 7:
		var sheen_from: float = lerpf(a_tail, a_lead, 0.22)
		_draw_crescent_mesh(canvas, offset, reach, 6.0, maxf(1.5, w * 0.56), sheen_from, a_lead, maxi(8, steps - 4), Color(pal.sheen, clampf(a * 0.96, 0.0, 1.0)), 0.64)
	# 4. Bright ivory razor leading edge along the outer curve.
	if age <= 5:
		var edge_from: float = lerpf(a_tail, a_lead, 0.30)
		_draw_crescent_mesh(canvas, offset, reach, 7.0, maxf(1.5, w * 0.25), edge_from, a_lead, maxi(8, steps - 6), Color(pal.edge, clampf(a * 1.08, 0.0, 1.0)), 0.58)
	# 5. Leading blade-tip pixel diamond glint on peak strike frames.
	if age <= 4:
		var tip_ang: float = lerpf(a_tail, a_lead, 0.93)
		var tip_pos: Vector2 = offset + Vector2.from_angle(tip_ang) * maxf(6.0, reach - 1.5)
		_draw_pixel_spark_diamond(canvas, tip_pos, 2 if age <= 2 else 1, Color(pal.edge, clampf(a * 1.1, 0.0, 1.0)), Color(pal.ink, ink_a))

static func draw_arc(canvas: CanvasItem, visual: Dictionary, tick: int, tint: Color) -> void:
	var age: int = tick - visual.born_tick
	if age < 0 or age >= 10: return
	var reach: float = visual.reach
	if reach <= 0: return
	var offset: Vector2 = visual.get("visual_offset", Vector2.ZERO).round()
	var is_companion: bool = bool(visual.get("is_companion", false))
	var alpha_mult: float = 0.72 if is_companion else 1.0
	var identity: StringName = visual.get("identity", &"single")
	var kind: StringName = visual.get("arc_kind", &"base")
	var fifth: bool = bool(visual.get("fifth", false)) or kind == &"spin"
	var burn: bool = bool(visual.get("burn", false))
	var frost: bool = bool(visual.get("frost", false))
	var pal := _palette_for_arc(identity, kind, fifth, tint)
	var fade: float = clampf(1.0 - age / 10.0, 0.0, 1.0)
	var center_angle: float = visual.direction.angle()
	var half: float = deg_to_rad(visual.angle * 0.5)
	var start: float = center_angle - half
	var end: float = center_angle + half
	var activation_id: int = int(visual.get("activation_id", 1))
	var swing_sign: float = -1.0 if (activation_id % 2 == 0) else 1.0
	if kind == &"secondary": swing_sign = -swing_sign

	# Complete true-reach outer glint on the initial hit ticks (readable hitbox boundary, no wireframe linger).
	if age <= 2:
		var rim_alpha: float = (0.72 if age == 0 else (0.42 if age == 1 else 0.2)) * alpha_mult
		canvas.draw_arc(offset, maxf(0.0, reach), start, end, 40 if visual.angle >= 360.0 else 20, Color(pal.edge, rim_alpha), 1.0)

	if kind == &"spin" or visual.angle >= 360.0:
		# Swordmaster 5th-hit 360° golden cyclone: twin opposing rotating tapered pixel crescents.
		var rot: float = center_angle + swing_sign * age * 0.44
		var span: float = deg_to_rad(155.0 if age <= 5 else 115.0)
		for blade_idx in 2:
			var lead: float = rot + blade_idx * PI
			var tail: float = lead - swing_sign * span
			_draw_crescent_band(canvas, offset, reach, tail, lead, float(pal.width), pal, age, fade, alpha_mult)
		# Crisp inner wind ring.
		if age <= 6:
			var inner_r: float = maxf(8.0, reach - 14.0)
			canvas.draw_arc(offset, inner_r, rot, rot + PI * 1.45, 24, Color(pal.sheen, fade * 0.65 * alpha_mult), 2.0)
	else:
		# Visually sweep slightly past the hit cone edges (+/-14°) for a sleek curving C-crescent silhouette.
		var vis_half: float = minf(PI * 0.58, half + deg_to_rad(14.0))
		var vis_start: float = center_angle - vis_half
		var vis_end: float = center_angle + vis_half
		var sweep_from: float = vis_start if swing_sign > 0.0 else vis_end
		var sweep_to: float = vis_end if swing_sign > 0.0 else vis_start
		# Fast whip: 65% on tick 0, 90% on tick 1, full 100% by tick 2; tail chases from tick 3..9.
		var lead_t: float = clampf(0.65 + age * 0.20, 0.0, 1.0)
		var tail_t: float = 0.0 if age <= 2 else clampf((age - 2.0) / 7.5, 0.0, 0.88)
		var a_lead: float = lerpf(sweep_from, sweep_to, lead_t)
		var a_tail: float = lerpf(sweep_from, sweep_to, tail_t)
		if absf(a_lead - a_tail) > 0.08:
			_draw_crescent_band(canvas, offset, reach, a_tail, a_lead, float(pal.width), pal, age, fade, alpha_mult)
		# Abyss 5th heavy cleave adds a crisp inner violet energy echo band.
		if identity == &"long" and fifth and age <= 5 and absf(a_lead - a_tail) > 0.12:
			var inner_r: float = maxf(10.0, reach - 13.0)
			_draw_crescent_mesh(canvas, offset, inner_r, 6.0, 4.5, a_tail, a_lead, 14, Color("e8d8ff", fade * 0.72 * alpha_mult), 0.68)

	# Deterministic trailing pixel sparks & elemental upgrade flecks (zero RNG).
	var spark_count: int = 4 if is_companion else (7 if fifth else 5)
	if age >= 1 and age <= 8:
		for i in range(spark_count):
			var u: float = (i + 0.5) / float(spark_count)
			var ang: float = lerpf(start, end, u) if visual.angle < 360.0 else (center_angle + u * TAU + age * 0.25)
			var radial_drift: float = -3.0 + ((i * 7 + activation_id * 3) % 5) - 2.0 + age * 1.15
			var pos: Vector2 = offset + Vector2.from_angle(ang) * maxf(6.0, reach + radial_drift)
			var s_alpha: float = clampf((1.0 - (age - 1) / 8.0) * alpha_mult, 0.0, 1.0)
			var sz: int = 2 if (age <= 4 and (i % 2 == 0 or fifth)) else 1
			_draw_pixel_pip(canvas, pos, sz, Color(pal.spark, s_alpha), Color(pal.ink, s_alpha * 0.85))
			if burn and i % 2 == 0:
				var ember_pos := pos + Vector2(0, -age * 0.55 - 2.0)
				_draw_pixel_pip(canvas, ember_pos, 2 if age <= 4 else 1, Color("f2b97e" if i % 4 == 0 else "ffe8ad", s_alpha), Color("09131e", s_alpha * 0.8))
			if frost and i % 2 == 1:
				var frost_pos := pos + Vector2.from_angle(ang) * -4.0
				_draw_pixel_spark_diamond(canvas, frost_pos, 1, Color("8fd8f5" if age > 3 else "e8fbff", s_alpha), Color("09131e", s_alpha * 0.75))

static func heal_text(actual: float) -> String:
	return "+%.1f" % actual

static func draw_heal(canvas: CanvasItem, font: Font, point: Vector2, actual: float, age: int, companion: bool = false) -> void:
	if age < 0 or age >= 36 or actual <= 0 or not is_finite(actual): return
	var tint = Color("8fc9c9") if companion else Color("9ee9ca")
	tint.a = clampf((36 - age) / 12.0, 0, 1)
	var phase: float = minf(age / 18.0, 1)
	for side in [-1, 1]:
		var from = (point + Vector2(side * (17 - phase * 10), 4 - phase * 9)).round()
		var to = (point + Vector2(side * (11 - phase * 7), -2 - phase * 8)).round()
		canvas.draw_line(from, to, Color(tint, tint.a * 0.65), 1)
	var text = heal_text(actual)
	var at = (point + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x / 2, -30 - minf(age, 24) * 0.4)).round()
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.02, 0.04, 0.06, tint.a))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tint)
