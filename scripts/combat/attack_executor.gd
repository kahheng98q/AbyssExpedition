class_name AttackExecutor
extends RefCounted

static func cooldown(frequency: float) -> int:
	return maxi(1, ceili(60.0 / frequency))

static func try_activate(actor, run, tick: int) -> bool:
	if OS.has_feature("debug") and actor.is_companion and not actor.debug_ai_enabled: return false
	if actor.health.dead or tick < actor.next_ready: return false
	var mods: Dictionary = run.astral_wheel.stat_modifiers(tick) if (actor.is_hero and run.astral_wheel != null) else {"damage_mult": 1.0, "frequency_mult": 1.0, "reach_mult": 1.0, "knockback_mult": 1.0, "grant_frost": false}
	var effective_reach: float = actor.stats.reach * float(mods.reach_mult)
	var target = TargetingService.nearest(actor.position, effective_reach, run.enemies)
	if target == null: return false
	var weapon = actor.profession.weapon
	var facing = actor.position.direction_to(target.position)
	actor.aim = facing
	actor.activations += 1
	actor.next_ready = tick + cooldown(actor.stats.frequency * float(mods.frequency_mult))
	actor.attack_until = tick + 12
	var value = actor.stats.damage * float(mods.damage_mult) * PassiveExecutor.activation_damage(actor) * (0.5 if actor.is_companion else 1.0)
	var policy = actor.profession.attack_policy
	if policy in [&"swordmaster", &"abyss_swordsman"]: SwordBranchAttacks.fire(actor, run, tick, facing, value)
	elif policy in [&"sharpshooter", &"star_hunter"]: BowBranchAttacks.fire(actor, run, tick, target, facing, value)
	elif policy in [&"elemental_sage", &"void_caster"]: MageBranchAttacks.fire(actor, run, tick, target, facing, value)
	var echo = run.catalog.upgrades[&"echo_strike"].effects[0]
	var extras = int(echo.amount) * run.progression.stacks.get(&"echo_strike", 0)
	var apply_frost: bool = run.progression.has(&"frost_mark") or bool(mods.grant_frost)
	var effective_knockback: float = actor.stats.knockback * float(mods.knockback_mult)
	for i in range(1 + extras):
		if i == 0 and policy != &"base": continue
		if weapon.mode == "arc":
			if i == 0: fire_arc(actor, run, tick, facing, value / actor.stats.damage, effective_reach, effective_knockback, apply_frost)
			else:
				var followup = {"due": tick + i * echo.followup_ticks, "origin": actor.position, "direction": facing, "reach": effective_reach, "angle": weapon.arc_angle, "damage": value * echo.secondary_scale, "knockback": effective_knockback, "burn": run.progression.has(&"ember_touch"), "frost": apply_frost}
				SwordBranchAttacks.attach_visual(actor, run, followup, followup.due, &"echo")
				run.followups.append(followup)
		else:
			fire_shot(actor, run, tick, target, facing, value, facing.orthogonal() * (i * 6 - extras * 3), effective_reach, effective_knockback, apply_frost)
	var fact = {"generation":run.generation,"tick":tick,"source_id":actor.actor_id,"is_companion":actor.is_companion,"weapon_mode":StringName(weapon.mode),"activation_id":actor.activations}
	fact.make_read_only()
	run.attack_committed.emit(fact)
	return true

static func fire_shot(actor, run, tick: int, target, facing: Vector2, value: float, offset: Vector2 = Vector2.ZERO, reach_override: float = -1.0, knockback_override: float = -1.0, frost_override: bool = false) -> void:
	var weapon = actor.profession.weapon
	var shot = run.catalog.scene("projectile").instantiate()
	shot.run = run
	shot.position = actor.position + offset
	shot.direction = facing
	shot.is_companion = actor.is_companion
	shot.visual_launch_offset = actor.visual().projectile_visual_offset
	shot.visual_target_distance = shot.position.distance_to(target.position)
	shot.speed = weapon.speed
	shot.damage = value
	shot.reach = reach_override if reach_override > 0.0 else actor.stats.reach
	shot.target_id = target.actor_id
	shot.homing = weapon.mode == "homing"
	shot.expires = tick + weapon.lifetime_ticks
	shot.knockback = knockback_override if knockback_override >= 0.0 else actor.stats.knockback
	shot.burn = run.progression.has(&"ember_touch") or PassiveExecutor.activation_burn(actor)
	shot.frost = run.progression.has(&"frost_mark") or frost_override
	shot.profession = actor.profession
	if actor.profession.attack_policy == &"sharpshooter": shot.hit_limit = actor.profession.pierce_limit
	if actor.profession.attack_policy == &"star_hunter": shot.bounces = 1
	if actor.profession.attack_policy == &"elemental_sage":
		shot.element = "fire" if actor.activations % 2 else "frost"
		shot.frost = shot.frost or shot.element == "frost"
	if actor.profession.attack_policy == &"sharpshooter": shot.hit_tag = &"pierce"
	elif shot.element == "frost": shot.hit_tag = &"frost"
	elif shot.element == "fire": shot.hit_tag = &"burn"
	elif shot.homing: shot.hit_tag = &"homing"
	run.projectiles.add_child(shot)

static func fire_arc(actor, run, tick: int, direction: Vector2, scale: float, reach_override: float = -1.0, knockback_override: float = -1.0, frost_override: bool = false) -> void:
	var hit = {"origin": actor.position, "direction": direction, "reach": reach_override if reach_override > 0.0 else actor.stats.reach, "angle": actor.profession.weapon.arc_angle, "damage": actor.stats.damage * scale, "knockback": knockback_override if knockback_override >= 0.0 else actor.stats.knockback, "burn": run.progression.has(&"ember_touch") or PassiveExecutor.activation_burn(actor), "frost": run.progression.has(&"frost_mark") or frost_override}
	SwordBranchAttacks.attach_visual(actor, run, hit, tick, &"base")
	run.create_arc(hit, tick)
