extends RefCounted
## Configurable native cell size, four-direction atlas. Presentation reads only the active simulation clock.
const OFFSETS = {"idle": 0, "move": 4, "attack": 10, "hurt": 14, "death": 16}
const COUNTS = {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}

static func state_for(dead: bool, hurt: bool, attacking: bool, moving: bool) -> String:
	if dead: return "death"
	if hurt: return "hurt"
	if attacking: return "attack"
	return "move" if moving else "idle"

static func direction_for(vector: Vector2, previous: int = 0) -> int:
	if vector.length_squared() < 0.01: return previous
	if absf(vector.x) > absf(vector.y): return 1 if vector.x > 0 else 3
	return 0 if vector.y > 0 else 2

static func frame_for(state: String, tick: int, age: int = 0) -> int:
	match state:
		"move": return 4 + (tick / 6) % 6
		"attack": return 10 + clampi(age / 3, 0, 3)
		"hurt": return 14 + clampi(age / 4, 0, 1)
		"death": return 16 + clampi(int(age * 8.0 / 60.0), 0, 5)
	return (tick / 10) % 4

static func sprite_rect(cell: Vector2i) -> Rect2:
	# Keep the previous foot/ground anchor while allowing a taller hood and cloak.
	return Rect2(Vector2(-cell.x / 2.0, 14 - cell.y), Vector2(cell))

static func sheet_for(visual: VisualSet, profession_id: StringName) -> Texture2D:
	return visual.profession_sprite_sheets.get(profession_id, visual.sprite_sheet)

static func draw_actor(canvas: Node2D, actor, tick: int, direction: int) -> int:
	var moving: bool = actor.velocity.length_squared() > 1
	var state = state_for(actor.health.dead, tick < actor.health.hurt_until, tick < actor.attack_until, moving)
	if state == "attack": direction = direction_for(actor.aim, direction)
	elif state == "move": direction = direction_for(actor.velocity, direction)
	var age: int = 0
	if state == "attack": age = tick - (actor.attack_until - 12)
	elif state == "hurt": age = tick - (actor.health.hurt_until - 8)
	elif state == "death": age = maxi(0, tick - actor.dead_at)
	# The base sheet never rotates, scales or interpolates individual pixels.
	var hurt_age: int = tick - (actor.health.hurt_until - 8)
	var hurt_flash: bool = not actor.health.dead and tick < actor.health.hurt_until and hurt_age >= 0 and hurt_age < 4
	var hurt_ring: bool = not actor.health.dead and tick < actor.health.hurt_until + 2
	canvas.draw_rect(Rect2(-9, 10, 18, 3), Color("09131e"))
	canvas.draw_set_transform(Vector2(0, 11), 0, Vector2(1, 0.35))
	var ring_color: Color = Color("ff9387") if hurt_ring else (Color("8aa9b1") if actor.is_companion else Color("a9e8d2"))
	canvas.draw_arc(Vector2.ZERO, 15, 0, TAU, 24, ring_color, 2 if hurt_ring else 1)
	canvas.draw_set_transform(Vector2.ZERO)
	var tint = Color.WHITE
	if hurt_flash: tint = Color(1.85, 1.45, 1.35, 1.0)
	elif not actor.health.dead and tick < actor.health.invulnerable_until and tick % 6 < 3: tint.a = 0.4
	var cell: Vector2i = actor.visual().sprite_cell_size
	var body_rect = sprite_rect(cell)
	# Integer step bob keeps legs alive while a fast attack animation interrupts the walk cycle.
	if state == "attack" and moving and (tick / 4) % 2 == 0: body_rect.position.y -= 1
	canvas.draw_texture_rect_region(sheet_for(actor.visual(), actor.profession.id), body_rect, Rect2(Vector2(frame_for(state, tick, age) * cell.x, direction * cell.y), Vector2(cell)), tint)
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
