class_name AstralLimitExecutor
extends RefCounted

static func execute(run, hero_id: StringName, entry: Dictionary, tick: int, power_mult: float = 1.0) -> void:
	if run == null or run.hero == null or run.hero.health.dead: return
	var hero = run.hero
	# Brief grace i-frames during real-time burst so Limit Breaks feel safe and heroic.
	hero.health.invulnerable_until = maxi(hero.health.invulnerable_until, tick + 45)
	var base_damage: float = hero.stats.damage * float(entry.get("limit_scale", 2.5)) * power_mult
	var radius: float = float(entry.get("limit_radius", 110.0))
	var kind: StringName = StringName(entry.get("limit_kind", "radiant_cross"))
	var accent := Color(String(entry.get("accent_hex", "f3dc9e")))
	var facing: Vector2 = hero.aim.normalized() if hero.aim.length_squared() > 0.01 else Vector2.RIGHT
	var nearest = TargetingService.nearest(hero.position, radius * 2.0, run.enemies)
	if nearest != null and nearest.position.distance_squared_to(hero.position) > 1.0:
		facing = hero.position.direction_to(nearest.position)
	match kind:
		&"radiant_cross":
			_spawn_ring(run, hero.position, radius, accent, tick + 18)
			var primary = {"origin": hero.position, "direction": facing, "reach": radius, "angle": 360.0, "damage": base_damage, "knockback": maxf(120.0, hero.stats.knockback * 1.4), "burn": run.progression.has(&"ember_touch"), "frost": run.progression.has(&"frost_mark"), "tag": &"heavy", "source": &"astral_limit"}
			SwordBranchAttacks.attach_visual(hero, run, primary, tick, &"whirlwind")
			run.create_arc(primary, tick)
			var secondary = {"due": tick + 8, "origin": hero.position, "direction": -facing, "reach": radius * 0.9, "angle": 360.0, "damage": base_damage * 0.55, "knockback": 80.0, "burn": run.progression.has(&"ember_touch"), "frost": run.progression.has(&"frost_mark"), "tag": &"heavy", "source": &"astral_limit"}
			SwordBranchAttacks.attach_visual(hero, run, secondary, tick + 8, &"echo")
			run.followups.append(secondary)
		&"gale_volley":
			_spawn_ring(run, hero.position, 42.0, accent, tick + 14)
			var count: int = 12
			for i in range(count):
				var angle := facing.angle() + TAU * float(i) / float(count)
				var dir := Vector2.from_angle(angle)
				_spawn_shot(run, hero, hero.position + dir * 6.0, dir, base_damage, 320.0, radius, tick + 50, 4, false, false, &"pierce")
		&"starfall_convergence":
			var targets := _sorted_enemies(hero.position, radius * 1.3, run.enemies)
			if targets.is_empty():
				_spawn_ring(run, hero.position, 72.0, accent, tick + 22)
			else:
				for i in range(5):
					var target = targets[i % targets.size()]
					var due := tick + 12 + i * 6
					run.delayed_impacts.append({"due": due, "target": target.actor_id, "radius": 58.0, "damage": base_damage, "frost": false, "source": &"astral_limit"})
					var sigil = run.create_warning(target.position, "circle", 58.0, Vector2.RIGHT, 360.0, due)
					sigil.style = &"starfall"
		&"sanctuary_choir":
			var heal_fraction := minf(0.55, 0.35 * power_mult)
			var before: float = hero.health.current
			hero.health.heal(hero.health.maximum * heal_fraction)
			var actual: float = hero.health.current - before
			if actual > 0.0:
				hero.activations += 1
				var healed = {"generation": run.generation, "tick": tick, "source_id": hero.actor_id, "is_companion": false, "activation_id": hero.activations, "request_id": run.request_id + 1, "actual_heal": actual, "source_position": Vector2(hero.position)}
				healed.make_read_only()
				run.branch_heal_applied.emit(healed)
			_spawn_ring(run, hero.position, radius, accent, tick + 20)
			for enemy in run.enemies:
				if enemy.health.dead: continue
				if enemy.position.distance_to(hero.position) <= radius:
					var push = hero.position.direction_to(enemy.position) if enemy.position != hero.position else Vector2.RIGHT
					run.queue_hit(enemy, base_damage, push, 180.0, false, false, &"heavy", &"astral_limit")
		&"sundering_cleave":
			_spawn_ring(run, hero.position, radius * 0.55, accent, tick + 16)
			var cleave = {"origin": hero.position, "direction": facing, "reach": radius, "angle": 150.0, "damage": base_damage, "knockback": 200.0, "burn": run.progression.has(&"ember_touch"), "frost": run.progression.has(&"frost_mark"), "tag": &"heavy", "source": &"astral_limit"}
			SwordBranchAttacks.attach_visual(hero, run, cleave, tick, &"heavy")
			run.create_arc(cleave, tick)
			if run.astral_wheel != null:
				run.astral_wheel.limit_guard_until = maxi(run.astral_wheel.limit_guard_until, tick + roundi(480 * power_mult))
		&"glacial_shatter":
			_spawn_ring(run, hero.position, radius, accent, tick + 22)
			for enemy in run.enemies:
				if enemy.health.dead: continue
				if enemy.position.distance_to(hero.position) <= radius:
					var push = hero.position.direction_to(enemy.position) if enemy.position != hero.position else Vector2.RIGHT
					run.queue_hit(enemy, base_damage, push, 90.0, false, true, &"frost", &"astral_limit")
					if not enemy.resistant:
						enemy.statuses.slow_until = maxi(enemy.statuses.slow_until, tick + 240)
						enemy.statuses.slow_fraction = maxf(enemy.statuses.slow_fraction, 0.35)
		&"tide_lantern_barrage":
			_spawn_ring(run, hero.position, 44.0, accent, tick + 14)
			var targets := _sorted_enemies(hero.position, radius * 1.4, run.enemies)
			for i in range(8):
				var angle := facing.angle() + TAU * float(i) / 8.0
				var dir := Vector2.from_angle(angle)
				var target_id: int = targets[i % targets.size()].actor_id if not targets.is_empty() else -1
				_spawn_shot(run, hero, hero.position + dir * 8.0, dir, base_damage, 260.0, radius * 1.4, tick + 72, 1, target_id >= 0, false, &"homing", target_id)
		_:
			execute_void_shockwave(run, tick, float(entry.get("limit_scale", 2.2)) * power_mult, radius, accent)

static func execute_void_shockwave(run, tick: int, scale: float, radius: float, tint: Color = Color("c6a6e8")) -> void:
	if run == null or run.hero == null or run.hero.health.dead: return
	var hero = run.hero
	_spawn_ring(run, hero.position, radius, tint, tick + 18)
	var dmg: float = hero.stats.damage * scale
	for enemy in run.enemies:
		if enemy.health.dead: continue
		if enemy.position.distance_to(hero.position) <= radius:
			var push = hero.position.direction_to(enemy.position) if enemy.position != hero.position else Vector2.RIGHT
			run.queue_hit(enemy, dmg, push, 110.0, false, false, &"heavy", &"astral_limit")

static func _spawn_ring(run, point: Vector2, radius: float, tint: Color, expires: int) -> void:
	var warning = run.create_warning(point, "circle", radius, Vector2.RIGHT, 360.0, expires)
	warning.style = &"astral_ring"
	warning.tint = tint
	warning.queue_redraw()

static func _spawn_shot(run, hero, origin: Vector2, direction: Vector2, damage: float, speed: float, reach: float, expires: int, hit_limit: int, homing: bool, frost: bool, hit_tag: StringName, target_id: int = -1) -> void:
	var shot = run.catalog.scene("projectile").instantiate()
	shot.run = run
	shot.position = origin
	shot.direction = direction
	shot.is_companion = false
	shot.speed = speed
	shot.damage = damage
	shot.reach = reach
	shot.target_id = target_id
	shot.homing = homing
	shot.expires = expires
	shot.knockback = 70.0
	shot.burn = run.progression.has(&"ember_touch")
	shot.frost = frost or run.progression.has(&"frost_mark")
	shot.profession = hero.profession
	shot.hit_limit = hit_limit
	shot.hit_tag = hit_tag
	shot.hit_source = &"astral_limit"
	run.projectiles.add_child(shot)

static func _sorted_enemies(origin: Vector2, radius: float, enemies: Array) -> Array:
	var list: Array = []
	for actor in enemies:
		if actor.health.dead: continue
		if actor.position.distance_to(origin) <= radius:
			list.append(actor)
	list.sort_custom(func(a, b):
		var da: float = a.position.distance_squared_to(origin)
		var db: float = b.position.distance_squared_to(origin)
		if is_equal_approx(da, db): return a.actor_id < b.actor_id
		return da < db)
	return list
