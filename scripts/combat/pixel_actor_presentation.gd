extends RefCounted
## Configurable native cell size, 4- or 8-direction atlas. Presentation reads only the active simulation clock.
## Direction rows: 0=S, 1=E, 2=N, 3=W (4-dir), plus 4=SE, 5=NE, 6=NW, 7=SW (8-dir).
const OFFSETS = {"idle": 0, "move": 4, "attack": 10, "hurt": 14, "death": 16}
const COUNTS = {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}
const DIR4_ANGLES := [PI * 0.5, 0.0, -PI * 0.5, PI]
const DIR8_ANGLES := [PI * 0.5, 0.0, -PI * 0.5, PI, PI * 0.25, -PI * 0.25, -PI * 0.75, PI * 0.75]
const HYSTERESIS_RAD := 0.105 # ~6 degrees prevents sector boundary flickering

static func state_for(dead: bool, hurt: bool, attacking: bool, moving: bool) -> String:
	if dead: return "death"
	if hurt: return "hurt"
	if attacking: return "attack"
	return "move" if moving else "idle"

static func sheet_directions(sheet: Texture2D, cell: Vector2i) -> int:
	if sheet == null or cell.y <= 0: return 4
	var rows: int = int(sheet.get_size().y) / cell.y
	if rows >= 8: return 8
	return 2 if rows <= 2 else 4

static func direction_for(vector: Vector2, previous: int = 0, hysteresis_rad: float = 0.0) -> int:
	if vector.length_squared() < 0.01: return clampi(previous, 0, 3)
	if hysteresis_rad > 0.0 and previous >= 0 and previous < 4:
		if absf(angle_difference(vector.angle(), DIR4_ANGLES[previous])) <= PI * 0.25 + hysteresis_rad:
			return previous
	if absf(vector.x) > absf(vector.y): return 1 if vector.x > 0 else 3
	return 0 if vector.y > 0 else 2

static func direction_for_8(vector: Vector2, previous: int = 0, hysteresis_rad: float = HYSTERESIS_RAD) -> int:
	if vector.length_squared() < 0.01: return clampi(previous, 0, 7)
	var ang: float = vector.angle()
	if hysteresis_rad > 0.0 and previous >= 0 and previous < 8:
		if absf(angle_difference(ang, DIR8_ANGLES[previous])) <= PI * 0.125 + hysteresis_rad:
			return previous
	var best_dir: int = 0
	var best_diff: float = 999.0
	for i in range(8):
		var diff: float = absf(angle_difference(ang, DIR8_ANGLES[i]))
		if diff < best_diff:
			best_diff = diff
			best_dir = i
	return best_dir

static func right_row_for(visual: VisualSet) -> int:
	if visual != null and visual.sprite_directions <= 2:
		return 0
	return 1

static func direction_for_sheet(vector: Vector2, directions: int, previous: int = 0, hysteresis_rad: float = HYSTERESIS_RAD) -> int:
	if directions <= 2:
		if vector.length_squared() < 0.01:
			return clampi(previous, 0, 1)
		if vector.x > 0.15: return 0
		if vector.x < -0.15: return 1
		return clampi(previous, 0, 1)
	if directions >= 8:
		return direction_for_8(vector, previous, hysteresis_rad)
	return direction_for(vector, clampi(previous, 0, 3), hysteresis_rad)

static func frame_for(state: String, tick: int, age: int = 0) -> int:
	match state:
		"move": return 4 + (tick / 5) % 6
		"attack": return 10 + clampi(age / 3, 0, 3)
		"hurt": return 14 + clampi(age / 4, 0, 1)
		"death": return 16 + clampi(int(age * 8.0 / 60.0), 0, 5)
	return (tick / 10) % 4

static func sprite_rect(cell: Vector2i) -> Rect2:
	# Keep the previous foot/ground anchor while allowing a taller hood and cloak.
	return Rect2(Vector2(-cell.x / 2.0, 14 - cell.y), Vector2(cell))

static func sheet_for(visual: VisualSet, profession_id: StringName) -> Texture2D:
	return visual.profession_sprite_sheets.get(profession_id, visual.sprite_sheet)

static func portrait_for(hero_def: CharacterDefinition, profession_id: StringName) -> Texture2D:
	if hero_def == null: return null
	if hero_def.visual_set != null and hero_def.visual_set.profession_portraits.has(profession_id):
		var tex = hero_def.visual_set.profession_portraits[profession_id]
		if tex is Texture2D: return tex
	return hero_def.portrait

static func _update_and_draw_foot_dust(canvas: Node2D, actor, tick: int, moving: bool, frame_col: int, motion: Dictionary) -> void:
	if motion.is_empty(): return
	var dust: Array = motion.get("dust", [])
	var last_col: int = int(motion.get("last_move_col", -1))
	if moving and not actor.health.dead and (frame_col == 4 or frame_col == 7) and frame_col != last_col:
		var move_dir: Vector2 = actor.velocity.normalized() if actor.velocity.length_squared() > 0.01 else Vector2.RIGHT
		dust.append({
			"world": actor.position + Vector2(0, 11) - move_dir * 4.0,
			"born": tick,
			"drift": -move_dir * 0.35 + Vector2(0, -0.15),
		})
		while dust.size() > 6:
			dust.pop_front()
	if frame_col >= 4 and frame_col <= 9:
		motion["last_move_col"] = frame_col
	elif not moving:
		motion["last_move_col"] = -1
	var kept: Array = []
	var ink := Color("09131e", 0.55)
	for puff in dust:
		var age: int = tick - int(puff.born)
		if age < 0 or age >= 10: continue
		kept.append(puff)
		var local_pos: Vector2 = (Vector2(puff.world) + Vector2(puff.drift) * float(age) - actor.position).round()
		if age <= 3:
			canvas.draw_rect(Rect2(local_pos.x - 1, local_pos.y - 1, 4, 3), ink)
			canvas.draw_rect(Rect2(local_pos.x, local_pos.y, 2, 1), Color("9da9a8", 0.85))
		elif age <= 6:
			canvas.draw_rect(Rect2(local_pos.x, local_pos.y, 2, 2), Color("7b8b91", 0.72))
		else:
			canvas.draw_rect(Rect2(local_pos.x, local_pos.y, 1, 1), Color("65757d", 0.5))
	motion["dust"] = kept

static func draw_actor(canvas: Node2D, actor, tick: int, direction: int, motion: Dictionary = {}) -> int:
	var moving: bool = actor.velocity.length_squared() > 1
	var state = state_for(actor.health.dead, tick < actor.health.hurt_until, tick < actor.attack_until, moving)
	var cell: Vector2i = actor.visual().sprite_cell_size
	var sheet: Texture2D = sheet_for(actor.visual(), actor.profession.id)
	var dirs: int = sheet_directions(sheet, cell)
	var age: int = 0
	if state == "attack": age = tick - (actor.attack_until - 12)
	elif state == "hurt": age = tick - (actor.health.hurt_until - 8)
	elif state == "death": age = maxi(0, tick - actor.dead_at)

	# Clock-driven continuous walk phase (strictly presentation, freezes on pause).
	var walk_ticks: int = tick
	if not motion.is_empty():
		var last_tick: int = int(motion.get("last_tick", -1))
		var dt_ticks: int = clampi(tick - last_tick, 0, 6) if (last_tick >= 0 and tick >= last_tick) else (1 if moving else 0)
		walk_ticks = int(motion.get("walk_ticks", 0))
		if moving and not actor.health.dead:
			walk_ticks += dt_ticks
		elif not moving:
			walk_ticks = 0
		motion["last_tick"] = tick
		motion["walk_ticks"] = walk_ticks

	# Smooth kiting: while moving + auto-attacking, snap facing to target during the crisp 7-tick strike peak
	# (2 ticks windup, 3 ticks cleaved impact hold, 2 ticks follow-through), then flow straight back into active stride.
	var kiting_attack: bool = (state == "attack" and moving)
	var strike_window: bool = (age >= 0 and age < 7)
	if state == "attack" and (not moving or strike_window):
		direction = direction_for_sheet(actor.aim, dirs, direction, HYSTERESIS_RAD)
	elif moving:
		direction = direction_for_sheet(actor.velocity, dirs, direction, HYSTERESIS_RAD)
	else:
		direction = clampi(direction, 0, dirs - 1)

	var frame_col: int
	if state == "move" or (kiting_attack and not strike_window):
		frame_col = 4 + (walk_ticks / 5) % 6
	elif kiting_attack and strike_window:
		frame_col = [10, 10, 11, 11, 11, 12, 12][age]
	else:
		frame_col = frame_for(state, tick, age)

	# The base sheet never rotates, scales or interpolates individual pixels.
	var hurt_age: int = tick - (actor.health.hurt_until - 8)
	var hurt_flash: bool = not actor.health.dead and tick < actor.health.hurt_until and hurt_age >= 0 and hurt_age < 4
	var hurt_ring: bool = not actor.health.dead and tick < actor.health.hurt_until + 2
	var ring_radius: float = 24.0 if cell.x > 112 else 15.0
	var shadow_half: float = 14.0 if cell.x > 112 else 9.0
	canvas.draw_rect(Rect2(-shadow_half, 10, shadow_half * 2.0, 3), Color("09131e"))
	canvas.draw_set_transform(Vector2(0, 11), 0, Vector2(1, 0.35))
	var ring_color: Color = Color("ff9387") if hurt_ring else (Color("8aa9b1") if actor.is_companion else Color("a9e8d2"))
	canvas.draw_arc(Vector2.ZERO, ring_radius, 0, TAU, 24, ring_color, 2 if hurt_ring else 1)
	canvas.draw_set_transform(Vector2.ZERO)
	_update_and_draw_foot_dust(canvas, actor, tick, moving, frame_col, motion)
	var tint = Color.WHITE
	if hurt_flash: tint = Color(1.85, 1.45, 1.35, 1.0)
	elif not actor.health.dead and tick < actor.health.invulnerable_until and tick % 6 < 3: tint.a = 0.4
	var body_rect = sprite_rect(cell)
	# Subtle integer stride lift keeps kiting strike frames alive on top of the active run.
	if kiting_attack and strike_window and (walk_ticks / 4) % 2 == 0:
		body_rect.position.y -= 1
	canvas.draw_texture_rect_region(sheet, body_rect, Rect2(Vector2(frame_col * cell.x, direction * cell.y), Vector2(cell)), tint)
	if state == "attack" and not actor.health.dead:
		draw_attack_flourish(canvas, actor, age, body_rect)
	if actor.profession.is_promotion and not actor.health.dead:
		draw_branch_signature(canvas, actor.profession.id, tick, body_rect, actor.visual().sprite_top_padding)
	if not actor.is_companion:
		var marker_y: float = body_rect.position.y + actor.visual().sprite_top_padding - 5
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-3, marker_y), Vector2(3, marker_y), Vector2(0, marker_y + 3)]), Color("f3dc9e"))
	return direction

static func enemy_direction_for(vector: Vector2, directions: int, previous: int = 0) -> int:
	if vector.length_squared() < 0.01:
		return clampi(previous, 0, directions - 1)
	if directions == 2:
		return 0 if vector.x >= 0.0 else 1
	return direction_for(vector, clampi(previous, 0, 3))

static func draw_enemy(canvas: Node2D, actor, tick: int, direction: int) -> int:
	var visual: VisualSet = actor.visual()
	var dirs: int = visual.sprite_directions
	var moving: bool = actor.velocity.length_squared() > 1.0
	var winding_up: bool = actor.ai_state == "warning"
	var attacking: bool = winding_up or actor.ai_state == "rush" or tick < actor.attack_until
	var hurt: bool = tick < actor.health.hurt_until
	var state: String = state_for(actor.health.dead, hurt, attacking, moving)
	if attacking:
		direction = enemy_direction_for(actor.aim, dirs, direction)
	elif moving:
		direction = enemy_direction_for(actor.velocity, dirs, direction)
	else:
		direction = clampi(direction, 0, dirs - 1)

	var frame_col: int = 0
	if state == "death":
		frame_col = frame_for("death", tick, maxi(0, tick - actor.dead_at))
	elif state == "hurt":
		frame_col = frame_for("hurt", tick, tick - (actor.health.hurt_until - 8))
	elif state == "attack":
		if winding_up:
			frame_col = 10 + ((tick / 8) % 2)
		else:
			var atk_age: int = maxi(0, tick - (actor.attack_until - 12)) if tick < actor.attack_until else (tick / 6) % 2 * 3
			frame_col = 12 + clampi(atk_age / 4, 0, 1)
	else:
		frame_col = frame_for(state, tick, 0)

	var cell: Vector2i = visual.sprite_cell_size
	var body_rect: Rect2 = sprite_rect(cell)
	var shadow_rx: float = clampf(cell.x * 0.30, 11.0, 42.0)
	if not actor.health.dead:
		canvas.draw_set_transform(Vector2(0, 11), 0, Vector2(1, 0.35))
		canvas.draw_circle(Vector2.ZERO, shadow_rx, Color(0.015, 0.025, 0.035, 0.65))
		if actor.corrupted:
			canvas.draw_arc(Vector2.ZERO, shadow_rx + 4.0, 0, TAU, 24, Color("cc8aff"), 2.0)
		canvas.draw_set_transform(Vector2.ZERO)

	var sheet: Texture2D = visual.corrupted_sprite_sheet if (actor.corrupted and visual.corrupted_sprite_sheet != null) else visual.sprite_sheet
	var hurt_age: int = tick - (actor.health.hurt_until - 8)
	var tint: Color = Color(1.9, 1.85, 1.85, 1.0) if (not actor.health.dead and hurt and hurt_age >= 0 and hurt_age < 4) else Color.WHITE
	canvas.draw_texture_rect_region(sheet, body_rect, Rect2(Vector2(frame_col * cell.x, direction * cell.y), Vector2(cell)), tint)

	if not actor.health.dead:
		var top_y: float = body_rect.position.y + visual.sprite_top_padding
		if actor.corrupted:
			var crest_y: float = top_y - 11.0
			_draw_pixel_diamond(canvas, Vector2(0, crest_y).round(), 2, Color("cc8aff"), Color("070d14"))
		if winding_up:
			var warn_r: float = clampf(cell.x * 0.34, 16.0, 44.0)
			canvas.draw_set_transform(Vector2(0, 11), 0, Vector2(1, 0.35))
			canvas.draw_arc(Vector2.ZERO, warn_r, 0, TAU, 24, Color("ffc240"), 2.0)
			canvas.draw_set_transform(Vector2.ZERO)
		if actor.resistant:
			var res_r: float = clampf(cell.x * 0.32, 14.0, 38.0)
			canvas.draw_set_transform(Vector2(0, 11), 0, Vector2(1, 0.35))
			canvas.draw_arc(Vector2.ZERO, res_r, 0.3, 2.8, 12, Color(0.65, 0.8, 1.0), 2.0)
			canvas.draw_set_transform(Vector2.ZERO)
	return direction

static func draw_attack_flourish(canvas: CanvasItem, actor, age: int, _body_rect: Rect2) -> void:
	# Crisp 1:1 pixel-art weapon-hand release glint/smear bridging character motion and attack VFX.
	if age < 0 or age > 7: return
	var visual: VisualSet = actor.visual()
	var aim: Vector2 = actor.aim.normalized() if actor.aim.length_squared() > 0.01 else Vector2.RIGHT
	var side: Vector2 = aim.orthogonal()
	var v_off: Vector2 = visual.melee_visual_offset if visual.melee_visual_offset != Vector2.ZERO else (visual.projectile_visual_offset if visual.projectile_visual_offset != Vector2.ZERO else Vector2(0, -26))
	var hand: Vector2 = (v_off + aim * 16.0).round()
	var alpha_mult: float = 0.72 if actor.is_companion else 1.0
	var policy: StringName = actor.profession.attack_policy
	var is_fifth: bool = actor.activations > 0 and actor.profession.fifth_interval > 0 and actor.activations % actor.profession.fifth_interval == 0
	var ink := Color("09131e", clampf((1.0 - age / 7.0) * 0.9 * alpha_mult, 0.0, 0.95))
	var mode: String = actor.profession.weapon.mode if actor.profession.weapon != null else "arc"
	if mode == "arc":
		if age > 6: return
		var fade: float = clampf((7.0 - age) / 7.0 * alpha_mult, 0.0, 1.0)
		var core := Color("c8eae6", fade)
		var hi := Color("fff8e2", fade)
		if policy == &"swordmaster":
			core = Color("f2cf72", fade)
			hi = Color("fffbe6", fade)
		elif policy == &"abyss_swordsman":
			core = Color("b688f2", fade)
			hi = Color("f4ebff", fade)
		# Curved multi-segment blade-tip kinetic slash whoosh tracing the pivoted sword swing.
		var swing_sign: float = -1.0 if (actor.activations % 2 == 0) else 1.0
		var sweep_u: float = clampf(age / 4.0, 0.0, 1.0)
		var base_r: float = 17.0 if (is_fifth or policy == &"abyss_swordsman") else 13.0
		var a_lead: float = swing_sign * lerpf(-0.95, 1.05, sweep_u)
		var a_tail: float = swing_sign * lerpf(-1.05, 0.35, sweep_u)
		var pts_arc := PackedVector2Array()
		for step_i in range(4):
			var st_u: float = step_i / 3.0
			var ang: float = lerpf(a_tail, a_lead, st_u)
			pts_arc.append((hand + aim.rotated(ang) * base_r).round())
		canvas.draw_polyline(pts_arc, ink, 4.0)
		canvas.draw_polyline(pts_arc, core, 2.0)
		if policy == &"swordmaster":
			# Twin opposing cross-slash glint for Swordmaster dual blades.
			var twin_pts := PackedVector2Array()
			for step_i in range(4):
				var st_u: float = step_i / 3.0
				var ang: float = -lerpf(a_tail, a_lead, st_u)
				twin_pts.append((hand + aim.rotated(ang) * (base_r - 2.0)).round())
			canvas.draw_polyline(twin_pts, ink, 3.0)
			canvas.draw_polyline(twin_pts, hi, 1.0)
		var tip_pos: Vector2 = pts_arc[pts_arc.size() - 1]
		if age <= 4:
			_draw_pixel_diamond(canvas, tip_pos, 3 if is_fifth else 2, hi, ink)
		if age >= 1 and age <= 5:
			var spark_p: Vector2 = (pts_arc[1] + aim.rotated(a_lead * 0.7) * (2.0 + age)).round()
			canvas.draw_rect(Rect2(spark_p.x - 1, spark_p.y - 1, 3, 3), ink)
			canvas.draw_rect(Rect2(spark_p.x, spark_p.y, 1, 1), hi)
	elif mode == "straight":
		if age > 6: return
		var fade: float = clampf((7.0 - age) / 7.0 * alpha_mult, 0.0, 1.0)
		var core := Color("d6f0d8", fade)
		var hi := Color("fff8df", fade)
		if policy == &"sharpshooter":
			core = Color("9ae89e", fade)
			hi = Color("f5e9b5", fade)
		elif policy == &"star_hunter":
			core = Color("8ad8ff", fade)
			hi = Color("fff5cc", fade)
		# Crisp bowstring draw-snap vibration + twin recoil air-burst chevrons.
		if age <= 3:
			var snap: float = 6.0 + age * 1.2
			var recoil_pull: float = -3.0 if age == 0 else (1.5 if age == 1 else 0.0)
			var bow_pt: Vector2 = (hand + aim * recoil_pull).round()
			canvas.draw_line((bow_pt - side * snap).round(), (bow_pt + side * snap).round(), ink, 3.0)
			canvas.draw_line((bow_pt - side * snap).round(), (bow_pt + side * snap).round(), core, 1.0)
			_draw_pixel_star(canvas, (hand + aim * 2.0).round(), hi, ink)
		for chev in range(2):
			var puff: Vector2 = (hand + aim * (5.0 + age * 2.2 - chev * 4.0)).round()
			var wing: float = 4.0 - chev * 1.0
			canvas.draw_line((puff - aim * 3.0 - side * wing).round(), puff, core, 1.0)
			canvas.draw_line((puff - aim * 3.0 + side * wing).round(), puff, core, 1.0)
	else:
		# Mage staff thrust pulse: advances dynamically with staff tip + rune ring & 4-point cast star.
		var fade: float = clampf((8.0 - age) / 8.0 * alpha_mult, 0.0, 1.0)
		var core := Color("c5b4f5", fade)
		var hi := Color("f7f2ff", fade)
		if policy == &"elemental_sage":
			var is_fire: bool = (actor.activations % 2) == 1
			core = Color("f2b97e", fade) if is_fire else Color("8fd8f5", fade)
			hi = Color("fff1cc", fade) if is_fire else Color("e8fbff", fade)
		elif policy == &"void_caster":
			core = Color("b682f5", fade)
			hi = Color("ede0ff", fade)
		var cast_tip: Vector2 = (v_off + aim * (14.0 + clampf(float(age), 0.0, 4.0) * 1.8)).round()
		var r: float = 4.0 + age * 1.5 + (2.0 if is_fifth else 0.0)
		canvas.draw_arc(cast_tip, r + 1.0, 0.0, TAU, 14, ink, 2.0)
		canvas.draw_arc(cast_tip, r, 0.0, TAU, 14, core, 1.0)
		if age <= 3:
			_draw_pixel_star(canvas, cast_tip, hi, ink)
		if age <= 5:
			for i in 4:
				var a: float = i * PI * 0.5 + age * 0.28
				var p: Vector2 = (cast_tip + Vector2.from_angle(a) * r).round()
				canvas.draw_rect(Rect2(p.x - 1, p.y - 1, 2, 2), hi)

static func draw_branch_signature(canvas: CanvasItem, profession_id: StringName, tick: int, body_rect: Rect2, top_pad: int, anchor: Vector2 = Vector2.ZERO) -> void:
	# Crisp 1:1 pixel-art branch visual signatures driven strictly by the active simulation/preview clock.
	var phase: float = tick * 0.065
	var center := anchor + Vector2(0, body_rect.position.y + body_rect.size.y * 0.56)
	var outline := Color("070d14")
	match profession_id:
		&"swordmaster":
			var glint := (anchor + Vector2(cos(phase) * 20.0, body_rect.position.y + top_pad + 18.0 + sin(phase * 2.0) * 3.0)).round()
			_draw_pixel_diamond(canvas, glint, 2, Color("f5e4a8"), outline)
		&"abyss_swordsman":
			var rune := (anchor + Vector2(-cos(phase) * 19.0, body_rect.position.y + top_pad + 20.0 + sin(phase) * 3.0)).round()
			_draw_pixel_diamond(canvas, rune, 2, Color("c49ef5"), outline)
		&"sharpshooter":
			# Emerald-gold precision crest above shoulder + sight glint.
			var bob := int(roundf(sin(phase) * 1.5))
			var crest := (anchor + Vector2(18, body_rect.position.y + top_pad + 14 + bob)).round()
			canvas.draw_rect(Rect2(crest + Vector2(-3, -1), Vector2(7, 3)), outline)
			canvas.draw_rect(Rect2(crest + Vector2(-2, 0), Vector2(5, 1)), Color("8de89a"))
			canvas.draw_rect(Rect2(crest + Vector2(0, -3), Vector2(1, 7)), Color("f2e6cb"))
		&"star_hunter":
			# Two orbiting celestial cyan/gold pixel stars.
			for i in 2:
				var a := phase + i * PI
				var pos := (center + Vector2(cos(a) * 22.0, sin(a) * 9.0)).round()
				_draw_pixel_star(canvas, pos, Color("84d8ff") if i == 0 else Color("f5e4a8"), outline)
		&"elemental_sage":
			# Twin orbiting fire (amber) and frost (ice-blue) elemental motes.
			for i in 2:
				var a := phase + i * PI
				var pos := (center + Vector2(cos(a) * 23.0, sin(a) * 10.0)).round()
				var core := Color("f5b26b") if i == 0 else Color("8fd8f5")
				var hi := Color("fff0cc") if i == 0 else Color("e0f8ff")
				_draw_pixel_orb(canvas, pos, core, hi, outline)
		&"void_caster":
			# Orbiting abyssal-violet runic diamonds (violet restricted to runes, never purple hero body).
			for i in 2:
				var a := -phase * 0.9 + i * PI
				var pos := (center + Vector2(cos(a) * 23.0, sin(a) * 10.0)).round()
				_draw_pixel_diamond(canvas, pos, 3, Color("b884f5") if i == 0 else Color("dfc8fa"), outline)

static func _draw_pixel_diamond(canvas: CanvasItem, at: Vector2, r: int, fill: Color, outline: Color) -> void:
	canvas.draw_rect(Rect2(at.x - r - 1, at.y - 1, (r + 1) * 2 + 1, 3), outline)
	canvas.draw_rect(Rect2(at.x - 1, at.y - r - 1, 3, (r + 1) * 2 + 1), outline)
	canvas.draw_rect(Rect2(at.x - r, at.y, r * 2 + 1, 1), fill)
	canvas.draw_rect(Rect2(at.x, at.y - r, 1, r * 2 + 1), fill)
	if r >= 2:
		canvas.draw_rect(Rect2(at.x - 1, at.y - 1, 3, 3), fill)

static func _draw_pixel_star(canvas: CanvasItem, at: Vector2, fill: Color, outline: Color) -> void:
	canvas.draw_rect(Rect2(at.x - 3, at.y - 1, 7, 3), outline)
	canvas.draw_rect(Rect2(at.x - 1, at.y - 3, 3, 7), outline)
	canvas.draw_rect(Rect2(at.x - 2, at.y, 5, 1), fill)
	canvas.draw_rect(Rect2(at.x, at.y - 2, 1, 5), fill)
	canvas.draw_rect(Rect2(at.x, at.y, 1, 1), Color.WHITE)

static func _draw_pixel_orb(canvas: CanvasItem, at: Vector2, fill: Color, hi: Color, outline: Color) -> void:
	canvas.draw_rect(Rect2(at.x - 3, at.y - 2, 6, 4), outline)
	canvas.draw_rect(Rect2(at.x - 2, at.y - 3, 4, 6), outline)
	canvas.draw_rect(Rect2(at.x - 2, at.y - 2, 4, 4), fill)
	canvas.draw_rect(Rect2(at.x - 1, at.y - 1, 2, 1), hi)
