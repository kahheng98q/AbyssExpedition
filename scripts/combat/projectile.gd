extends Node2D

var run
var direction: Vector2 = Vector2.RIGHT
var speed: float = 240.0
var damage: float = 20.0
var reach: float = 160.0
var target_id: int = -1
var expires: int = 0
var homing: bool = false
var hostile: bool = false
var burn: bool = false
var frost: bool = false
var knockback: float = 80.0
var profession: ProfessionDefinition
var hit_limit: int = 1
var hit_ids: Array[int] = []
var bounces: int = 0
var hit_tag: StringName = &"straight"
var hit_source: StringName = &""
var element: String = ""
var is_companion: bool = false
# Height is presentation only: collision path and damage remain ground based.
var visual_launch_offset: Vector2 = Vector2.ZERO
var visual_target_distance: float = 1.0
var visual_travelled: float = 0.0

func impact_tag() -> StringName:
	if hostile: return &"normal"
	if hit_tag == &"straight":
		if frost: return &"frost"
		if burn: return &"burn"
	return hit_tag

func simulate(tick: int) -> void:
	if tick >= expires:
		queue_free()
		return
	if homing:
		var target = run.actor_by_id(target_id)
		if target == null or target.health.dead or position.distance_to(target.position) > reach:
			target = TargetingService.nearest(position, reach, run.enemies.filter(func(actor): return not hit_ids.has(actor.actor_id)))
		if target == null:
			queue_free()
			return
		target_id = target.actor_id
		direction = position.direction_to(target.position)
	var end = position + direction * speed / 60.0
	var candidates = run.party if hostile else run.enemies
	# Swept segment avoids tunnelling; first victim along the shot, spawn order on ties.
	var victim = null
	var best = INF
	for actor in candidates:
		if actor.health.dead or hit_ids.has(actor.actor_id): continue
		var closest = Geometry2D.get_closest_point_to_segment(actor.position, position, end)
		if closest.distance_to(actor.position) <= (24 if actor.is_boss else 9):
			var distance = position.distance_squared_to(closest)
			if distance < best or (is_equal_approx(distance, best) and victim != null and actor.actor_id < victim.actor_id):
				victim = actor
				best = distance
	if visual_launch_offset != Vector2.ZERO: visual_travelled += position.distance_to(end)
	var origin = position
	position = end
	if victim != null:
		run.queue_hit(victim, damage, direction, knockback, burn, frost, impact_tag(), hit_source)
		hit_ids.append(victim.actor_id)
		MageBranchAttacks.impact(self, victim, tick)
		if bounces > 0:
			bounces -= 1
			var remaining = run.enemies.filter(func(actor): return not hit_ids.has(actor.actor_id))
			var second = TargetingService.nearest(victim.position, reach, remaining)
			if second == null: queue_free()
			else:
				position = victim.position
				target_id = second.actor_id
				direction = position.direction_to(second.position)
				homing = true
				hit_limit = 2
		elif hit_ids.size() >= hit_limit: queue_free()
		elif hit_limit > 1 and not homing:
			# Pierce every intersected actor in this sweep, including at high speed.
			var intersections = []
			for actor in candidates:
				if actor.health.dead or hit_ids.has(actor.actor_id): continue
				var point = Geometry2D.get_closest_point_to_segment(actor.position, origin, end)
				if point.distance_to(actor.position) <= (24 if actor.is_boss else 9):
					intersections.append({"actor": actor, "distance": origin.distance_squared_to(point)})
			intersections.sort_custom(func(a, b): return a.distance < b.distance if not is_equal_approx(a.distance, b.distance) else a.actor.actor_id < b.actor.actor_id)
			for hit in intersections:
				if hit_ids.size() >= hit_limit: break
				run.queue_hit(hit.actor, damage, direction, knockback, burn, frost, impact_tag(), hit_source)
				hit_ids.append(hit.actor.actor_id)
			if hit_ids.size() >= hit_limit: queue_free()
	queue_redraw()

func visual_offset() -> Vector2:
	return (visual_launch_offset * maxf(0.0, 1.0 - visual_travelled / maxf(1.0, visual_target_distance))).round()

func _draw_pixel_pip(at: Vector2, sz: int, fill: Color, outline: Color) -> void:
	var p := at.round()
	draw_rect(Rect2(p.x - 1, p.y - 1, sz + 2, sz + 2), outline)
	draw_rect(Rect2(p.x, p.y, sz, sz), fill)

func _draw() -> void:
	if visual_launch_offset != Vector2.ZERO: draw_set_transform(visual_offset())
	var dir: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	var side: Vector2 = dir.orthogonal()
	var alpha_mult: float = 0.74 if (is_companion and not hostile) else 1.0
	var ink := Color("09131e", 0.94 * alpha_mult)
	var tick_now: int = run.clock.tick if run != null else 0
	if hostile:
		# Distinct crimson-orange enemy bolt so hostile shots never blend with hero VFX.
		for i in range(2, 0, -1):
			_draw_pixel_pip(-dir * (i * 4.5), 2, Color(1.0, 0.36, 0.25, 0.72 - i * 0.22), Color("09131e", 0.65))
		draw_rect(Rect2(-4, -4, 8, 8), Color("09131e"))
		draw_rect(Rect2(-3, -3, 6, 6), Color("ff4d3b"))
		draw_rect(Rect2(-1, -1, 2, 2), Color("ffd88a"))
		return
	var policy: StringName = profession.attack_policy if profession != null else &"base"
	if policy == &"star_hunter":
		# Star Hunter: celestial gold/cyan star-tipped arrow + stepped starlight trail.
		for i in range(3, 0, -1):
			var pip_a: float = clampf((0.82 - i * 0.2) * alpha_mult, 0.15, 1.0)
			var pip_c := Color("8ad8ff", pip_a) if i % 2 == 1 else Color("f8e3a2", pip_a)
			_draw_pixel_pip(-dir * (i * 5.0 + 3.0) + side * (1.0 if (i + tick_now / 3) % 2 == 0 else -1.0), 2 if i == 1 else 1, pip_c, Color("09131e", pip_a * 0.85))
		draw_line((-dir * 11.0).round(), (dir * 5.0).round(), ink, 4.0)
		draw_line((-dir * 10.0).round(), (dir * 4.0).round(), Color("8ad8ff", alpha_mult), 2.0)
		var tip := (dir * 6.0).round()
		draw_rect(Rect2(tip.x - 3, tip.y - 1, 7, 3), ink)
		draw_rect(Rect2(tip.x - 1, tip.y - 3, 3, 7), ink)
		draw_rect(Rect2(tip.x - 2, tip.y, 5, 1), Color("fff6cc", alpha_mult))
		draw_rect(Rect2(tip.x, tip.y - 2, 1, 5), Color("fff6cc", alpha_mult))
	elif homing:
		# Mage bolts: crisp dark-outlined elemental / void / arcane pixel star-orbs.
		var core := Color("b49cf2", alpha_mult)
		var hi := Color("fff8e6", alpha_mult)
		var trail_c := Color("9178d6", alpha_mult)
		if element == "fire":
			core = Color("f2b97e", alpha_mult)
			hi = Color("fff2cc", alpha_mult)
			trail_c = Color("d99457", alpha_mult)
		elif element == "frost":
			core = Color("8fd8f5", alpha_mult)
			hi = Color("ecfcff", alpha_mult)
			trail_c = Color("62b6de", alpha_mult)
		elif policy == &"void_caster":
			core = Color("a674e8", alpha_mult)
			hi = Color("f2e6ff", alpha_mult)
			trail_c = Color("6e47a8", alpha_mult)
		for i in range(4, 0, -1):
			var ta: float = clampf((0.88 - i * 0.18) * alpha_mult, 0.12, 1.0)
			var wobble: float = 1.0 if ((i + tick_now / 2) % 2 == 0) else -1.0
			_draw_pixel_pip(-dir * (i * 4.0 + 1.0) + side * wobble * (0.6 if i >= 2 else 0.0), 3 if i == 1 else (2 if i == 2 else 1), Color(trail_c, ta), Color("09131e", ta * 0.85))
		var poly := PackedVector2Array([Vector2(0, -5), Vector2(5, 0), Vector2(0, 5), Vector2(-5, 0)])
		var poly_ink := PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)])
		draw_colored_polygon(poly_ink, ink)
		draw_colored_polygon(poly, core)
		draw_rect(Rect2(-2, -1, 4, 2), hi)
		draw_rect(Rect2(-1, -2, 2, 4), hi)
		if element == "frost":
			draw_line(Vector2(-4, -4), Vector2(4, 4), Color("e8fbff", alpha_mult * 0.8), 1.0)
			draw_line(Vector2(-4, 4), Vector2(4, -4), Color("e8fbff", alpha_mult * 0.8), 1.0)
	else:
		# Base Archer / Sharpshooter arrows: dark-outlined pixel shaft, feathered fletching, bright head.
		var is_pierce: bool = policy == &"sharpshooter"
		var shaft_c := Color("9ee69a", alpha_mult) if is_pierce else Color("c7d9c2", alpha_mult)
		var head_c := Color("fff8dc", alpha_mult)
		var fletch_c := Color("e6c46a", alpha_mult) if is_pierce else Color("89c4ba", alpha_mult)
		var back: float = 14.0 if is_pierce else 11.0
		var front: float = 8.0 if is_pierce else 6.0
		# Crisp speed streak behind arrow.
		draw_line((-dir * (back + 9.0)).round(), (-dir * (back + 1.0)).round(), Color(shaft_c, 0.34 * alpha_mult), 2.0)
		if is_pierce:
			var chev := (-dir * (back + 4.0)).round()
			draw_line((chev - dir * 3.0 - side * 3.0).round(), chev, Color("fff6d1", 0.72 * alpha_mult), 1.0)
			draw_line((chev - dir * 3.0 + side * 3.0).round(), chev, Color("fff6d1", 0.72 * alpha_mult), 1.0)
		# Dark outline + shaft.
		draw_line((-dir * back).round(), (dir * front).round(), ink, 4.0)
		draw_line((-dir * (back - 1.0)).round(), (dir * (front - 1.0)).round(), shaft_c, 2.0)
		# Feathered tail fletching.
		var tail_base := (-dir * (back - 2.0)).round()
		draw_line(tail_base, (tail_base - dir * 3.0 + side * 3.0).round(), fletch_c, 2.0)
		draw_line(tail_base, (tail_base - dir * 3.0 - side * 3.0).round(), fletch_c, 2.0)
		# Razor arrowhead.
		var tip := (dir * front).round()
		draw_line(tip, (tip - dir * 4.0 + side * 3.0).round(), ink, 3.0)
		draw_line(tip, (tip - dir * 4.0 - side * 3.0).round(), ink, 3.0)
		draw_line(tip, (tip - dir * 3.0 + side * 2.0).round(), head_c, 1.0)
		draw_line(tip, (tip - dir * 3.0 - side * 2.0).round(), head_c, 1.0)
		draw_rect(Rect2(tip.x - 1, tip.y - 1, 2, 2), head_c)
	# Elemental run-upgrade flecks on non-elemental friendly projectiles.
	if burn and element != "fire":
		_draw_pixel_pip(-dir * 8.0 + side * 3.0, 2, Color("f2b97e", 0.85 * alpha_mult), ink)
	if frost and element != "frost":
		_draw_pixel_pip(-dir * 8.0 - side * 3.0, 2, Color("8fd8f5", 0.85 * alpha_mult), ink)
