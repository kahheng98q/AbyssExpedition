class_name PassiveExecutor
extends RefCounted

static func starting(actor) -> void:
	if actor.passive != null and actor.passive.effect_kind == &"starting_speed":
		actor.stats.speed *= 1.0 + actor.passive.magnitude
	if actor.passive != null and actor.passive.effect_kind == &"starting_reach":
		actor.stats.reach *= 1.0 + actor.passive.magnitude
	if actor.passive != null and actor.passive.effect_kind == &"starting_frequency":
		actor.stats.frequency *= 1.0 + actor.passive.magnitude

static func activation_damage(actor) -> float:
	if actor.passive == null: return 1.0
	actor.passive_activations += 1
	if actor.passive.effect_kind in [&"fifth_damage", &"ember_strikes"] and actor.passive_activations % actor.passive.activation_interval == 0:
		return 1.0 + actor.passive.magnitude
	return 1.0

static func activation_burn(actor) -> bool:
	if actor.passive == null or actor.passive.effect_kind != &"ember_strikes": return false
	return actor.passive_activations > 0 and actor.passive_activations % actor.passive.activation_interval == 0

static func incoming(actor, tick: int = 0) -> float:
	if actor.passive != null and actor.passive.effect_kind == &"incoming_reduction": return 1.0 - actor.passive.magnitude
	if actor.passive != null and actor.passive.effect_kind == &"interval_guard" and actor.bastion_interval != tick / actor.passive.period_ticks: return 1.0 - actor.passive.magnitude
	return 1.0

static func accepted_hit(actor, tick: int) -> void:
	if actor.passive != null and actor.passive.effect_kind == &"interval_guard": actor.bastion_interval = tick / actor.passive.period_ticks

static func periodic(run, tick: int) -> void:
	for actor in run.party:
		if actor.health.dead or actor.passive == null: continue
		var kind: StringName = actor.passive.effect_kind
		if kind not in [&"party_heal", &"periodic_brood_swarm", &"periodic_tide_eruption"]: continue
		if tick <= 0 or tick % actor.passive.period_ticks != 0 or actor.last_passive_tick == tick: continue
		actor.last_passive_tick = tick
		if kind == &"party_heal":
			var target = null
			for member in run.party:
				if member.health.dead: continue
				if target == null or member.health.current / member.health.maximum < target.health.current / target.health.maximum: target = member
			if target != null: target.health.heal(target.health.maximum * actor.passive.magnitude)
		elif kind == &"periodic_brood_swarm":
			_fire_brood_swarm(actor, run, tick)
		elif kind == &"periodic_tide_eruption":
			_fire_tide_eruption(actor, run, tick)

static func _fire_brood_swarm(actor, run, tick: int) -> void:
	var reach: float = actor.passive.radius if actor.passive.radius > 0.0 else 240.0
	var targets: Array = []
	for enemy in run.enemies:
		if enemy.health.dead: continue
		if actor.position.distance_to(enemy.position) <= reach:
			targets.append(enemy)
	if targets.is_empty(): return
	targets.sort_custom(func(a, b):
		var da: float = a.position.distance_squared_to(actor.position)
		var db: float = b.position.distance_squared_to(actor.position)
		if is_equal_approx(da, db): return a.actor_id < b.actor_id
		return da < db)
	var dmg: float = actor.stats.damage * actor.passive.magnitude * (0.5 if actor.is_companion else 1.0)
	var base_dir: Vector2 = actor.position.direction_to(targets[0].position)
	for i in range(3):
		var tgt = targets[i % targets.size()]
		var dir: Vector2 = base_dir.rotated(deg_to_rad((i - 1) * 24.0))
		var shot = run.catalog.scene("projectile").instantiate()
		shot.run = run
		shot.position = actor.position + dir * 8.0
		shot.direction = dir
		shot.is_companion = actor.is_companion
		shot.visual_launch_offset = actor.visual().projectile_visual_offset
		shot.visual_target_distance = shot.position.distance_to(tgt.position)
		shot.speed = 235.0
		shot.damage = dmg
		shot.reach = reach
		shot.target_id = tgt.actor_id
		shot.homing = true
		shot.expires = tick + 80
		shot.knockback = 45.0
		shot.burn = run.progression.has(&"ember_touch")
		shot.frost = run.progression.has(&"frost_mark")
		shot.profession = actor.profession
		shot.hit_tag = &"homing"
		shot.hit_source = &"passive"
		run.projectiles.add_child(shot)

static func _fire_tide_eruption(actor, run, tick: int) -> void:
	var target = TargetingService.nearest(actor.position, 220.0, run.enemies)
	if target == null: return
	var radius: float = actor.passive.radius if actor.passive.radius > 0.0 else 52.0
	var dmg: float = actor.stats.damage * actor.passive.magnitude * (0.5 if actor.is_companion else 1.0)
	var due: int = tick + 18
	run.delayed_impacts.append({
		"due": due,
		"target": target.actor_id,
		"radius": radius,
		"damage": dmg,
		"frost": run.progression.has(&"frost_mark"),
		"source": &"passive",
	})
	var sigil = run.create_warning(target.position, "circle", radius, Vector2.RIGHT, 360.0, due)
	sigil.style = &"starfall"
	sigil.tint = Color("c6a6e8")
