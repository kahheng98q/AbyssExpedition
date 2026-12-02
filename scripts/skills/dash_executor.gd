class_name DashExecutor
extends RefCounted

signal dash_executed(policy: StringName, origin: Vector2, dest: Vector2, tick: int)

const LUNGE_TICKS := 10
const MAX_AFTERIMAGES := 8
const DASH_BUFFER_TICKS := 6

var cooldown_until: int = 0
var cooldown_total: int = 1
var dashing_until: int = -100
var dash_direction: Vector2 = Vector2.RIGHT
var dash_speed: float = 0.0
var dash_policy: StringName = &"blade_lunge"
var dash_hit_ids: Dictionary = {}
var dash_heal_accum: float = 0.0
var dash_end_pending: bool = false
var afterimages: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var total_dashes: int = 0
var buffered_until: int = -1
var buffered_direction: Vector2 = Vector2.ZERO
var ready_flash_until: int = -100
var _was_cooling: bool = false

func is_dashing(tick: int) -> bool:
	return tick < dashing_until

func ready(tick: int) -> bool:
	return tick >= cooldown_until and not is_dashing(tick)

func has_buffered(tick: int) -> bool:
	return buffered_until >= tick

func buffer_press(move_direction: Vector2, tick: int) -> void:
	buffered_until = tick + DASH_BUFFER_TICKS
	buffered_direction = move_direction

func clear_buffer() -> void:
	buffered_until = -1
	buffered_direction = Vector2.ZERO

func cooldown_fraction(tick: int) -> float:
	if tick >= cooldown_until: return 0.0
	return clampf(float(cooldown_until - tick) / float(maxi(1, cooldown_total)), 0.0, 1.0)

func reset_cooldown(tick: int) -> void:
	cooldown_until = tick
	cooldown_total = 1
	clear_buffer()

func try_trigger(run, move_direction: Vector2, tick: int) -> bool:
	if run == null or run.hero == null or run.hero.health.dead: return false
	if not ready(tick): return false
	clear_buffer()
	_was_cooling = true
	var hero = run.hero
	var prof: ProfessionDefinition = hero.profession
	var dir: Vector2 = move_direction.normalized() if move_direction.length_squared() > 0.01 else (hero.aim.normalized() if hero.aim.length_squared() > 0.01 else Vector2.RIGHT)
	hero.aim = dir
	dash_policy = prof.dash_policy
	dash_direction = dir
	dash_hit_ids.clear()
	dash_heal_accum = 0.0
	var syn: Dictionary = run.active_skills.synergy_stats(run, tick) if run.active_skills != null else {"damage": hero.stats.damage, "haste": 1.0, "reach_mult": 1.0, "burn": run.progression.has(&"ember_touch"), "frost": run.progression.has(&"frost_mark")}
	var cd_ticks: int = maxi(108, roundi(float(prof.dash_cooldown_ticks) / clampf(float(syn.haste), 0.75, 2.0)))
	cooldown_until = tick + cd_ticks
	cooldown_total = cd_ticks
	hero.health.invulnerable_until = maxi(hero.health.invulnerable_until, tick + prof.dash_iframe_ticks)
	var origin: Vector2 = hero.position
	var dest: Vector2 = (origin + dir * prof.dash_distance).clamp(Vector2(8, 8), Vector2(952, 532))
	var tint: Color = prof.visual_set.palette
	total_dashes += 1
	if dash_policy in [&"phase_blink", &"prism_blink", &"rift_blink"]:
		_execute_blink(run, hero, prof, origin, dest, dir, tick, syn, tint)
	elif dash_policy in [&"evasive_vault", &"sniper_vault", &"star_vault"]:
		_start_lunge(hero, origin, dest, dir, tick, tint)
		_fire_vault_arrows(run, hero, origin, dir, tick, syn)
	else:
		_start_lunge(hero, origin, dest, dir, tick, tint)
		dash_end_pending = true
	dash_executed.emit(dash_policy, origin, dest, tick)
	return true

func simulate(run, tick: int) -> void:
	if _was_cooling and tick >= cooldown_until:
		_was_cooling = false
		if total_dashes > 0:
			ready_flash_until = tick + 14
	for item in afterimages.duplicate():
		if tick >= int(item.expires): afterimages.erase(item)
	for item in bursts.duplicate():
		if tick >= int(item.expires): bursts.erase(item)
	if run == null or run.hero == null or run.hero.health.dead: return
	var hero = run.hero
	if is_dashing(tick):
		var remaining: int = dashing_until - tick
		if remaining % 3 == 0:
			_add_afterimage(hero.position, dash_direction, hero.profession.visual_set.palette, tick)
		# Swordsman lunges cleave enemies encountered along the dash path.
		if dash_policy in [&"blade_lunge", &"whirl_lunge", &"abyss_cleave_lunge"]:
			_apply_lunge_cleave(run, hero, tick)
	elif dash_end_pending:
		dash_end_pending = false
		_finish_swordsman_lunge(run, hero, tick)

func active_velocity(tick: int) -> Vector2:
	return dash_direction * dash_speed if is_dashing(tick) else Vector2.ZERO

func _start_lunge(hero, origin: Vector2, dest: Vector2, dir: Vector2, tick: int, tint: Color) -> void:
	dashing_until = tick + LUNGE_TICKS
	var dist: float = origin.distance_to(dest)
	dash_speed = (dist / float(LUNGE_TICKS)) * 60.0
	_add_afterimage(origin, dir, tint, tick)

func _apply_lunge_cleave(run, hero, tick: int) -> void:
	var syn: Dictionary = run.active_skills.synergy_stats(run, tick) if run.active_skills != null else {"damage": hero.stats.damage, "reach_mult": 1.0, "burn": false, "frost": false}
	var scale: float = 0.85 if dash_policy == &"blade_lunge" else 1.05
	var dmg: float = float(syn.damage) * scale
	var cleave_r: float = 34.0 * clampf(float(syn.reach_mult), 0.9, 1.5)
	for enemy in run.enemies:
		if enemy.health.dead or dash_hit_ids.has(enemy.actor_id): continue
		if enemy.position.distance_to(hero.position) <= cleave_r:
			dash_hit_ids[enemy.actor_id] = true
			run.queue_hit(enemy, dmg, dash_direction, 95.0, bool(syn.burn), bool(syn.frost), &"heavy", &"dash")
			# Abyss Swordsman heals 3% max HP per enemy cleaved (capped at 12% per dash).
			if dash_policy == &"abyss_cleave_lunge" and dash_heal_accum < 0.12:
				var slice_frac: float = minf(0.03, 0.12 - dash_heal_accum)
				dash_heal_accum += slice_frac
				var before: float = hero.health.current
				hero.health.heal(hero.health.maximum * slice_frac)
				var actual: float = hero.health.current - before
				if actual > 0.0:
					hero.activations += 1
					var healed := {"generation": run.generation, "tick": tick, "source_id": hero.actor_id, "is_companion": false, "activation_id": hero.activations, "request_id": run.request_id + 1, "actual_heal": actual, "source_position": Vector2(hero.position)}
					healed.make_read_only()
					run.branch_heal_applied.emit(healed)

func _finish_swordsman_lunge(run, hero, tick: int) -> void:
	var syn: Dictionary = run.active_skills.synergy_stats(run, tick) if run.active_skills != null else {"damage": hero.stats.damage, "reach_mult": 1.0, "burn": false, "frost": false}
	if dash_policy == &"whirl_lunge":
		var spin_r: float = 58.0 * clampf(float(syn.reach_mult), 0.9, 1.5)
		var spin := {"origin": hero.position, "direction": dash_direction, "reach": spin_r, "angle": 360.0, "damage": float(syn.damage) * 1.15, "knockback": 115.0, "burn": bool(syn.burn), "frost": bool(syn.frost), "tag": &"heavy", "source": &"dash"}
		SwordBranchAttacks.attach_visual(hero, run, spin, tick, &"spin")
		run.create_arc(spin, tick)
		bursts.append({"position": hero.position, "radius": spin_r, "color": Color("f3dc9e"), "born": tick, "expires": tick + 14})
	elif dash_policy == &"abyss_cleave_lunge":
		var reach: float = 68.0 * clampf(float(syn.reach_mult), 0.9, 1.5)
		var cleave := {"origin": hero.position, "direction": dash_direction, "reach": reach, "angle": 140.0, "damage": float(syn.damage) * 1.20, "knockback": 125.0, "burn": bool(syn.burn), "frost": bool(syn.frost), "tag": &"heavy", "source": &"dash"}
		SwordBranchAttacks.attach_visual(hero, run, cleave, tick, &"heavy")
		run.create_arc(cleave, tick)
		bursts.append({"position": hero.position, "radius": 44.0, "color": Color("a780ce"), "born": tick, "expires": tick + 14})
	else:
		var reach: float = 52.0 * clampf(float(syn.reach_mult), 0.9, 1.4)
		var arc := {"origin": hero.position, "direction": dash_direction, "reach": reach, "angle": 120.0, "damage": float(syn.damage) * 0.70, "knockback": 90.0, "burn": bool(syn.burn), "frost": bool(syn.frost), "tag": &"arc", "source": &"dash"}
		SwordBranchAttacks.attach_visual(hero, run, arc, tick, &"base")
		run.create_arc(arc, tick)

func _fire_vault_arrows(run, hero, origin: Vector2, dash_dir: Vector2, tick: int, syn: Dictionary) -> void:
	var target = TargetingService.nearest(origin, 220.0, run.enemies)
	var fire_dir: Vector2 = origin.direction_to(target.position) if target != null and target.position != origin else -dash_dir
	var count: int = 5 if dash_policy == &"star_vault" else 3
	var spread: float = 16.0 if count == 3 else 13.0
	var dmg: float = float(syn.damage) * (0.95 if dash_policy == &"sniper_vault" else (0.72 if dash_policy == &"star_vault" else 0.70))
	var pierce: int = 3 if dash_policy == &"sniper_vault" else 1
	var bounces: int = 1 if dash_policy == &"star_vault" else 0
	var speed: float = 310.0 if dash_policy == &"sniper_vault" else 255.0
	var tag: StringName = &"pierce" if dash_policy == &"sniper_vault" else (&"homing" if dash_policy == &"star_vault" else &"normal")
	for i in range(count):
		var deg: float = (float(i) - float(count - 1) * 0.5) * spread
		var dir: Vector2 = fire_dir.rotated(deg_to_rad(deg))
		ActiveSkillExecutor._spawn_skill_shot(run, origin + dir * 6.0, dir, dmg, speed, 195.0, tick + 45, pierce, false, bool(syn.burn), bool(syn.frost), tag, bounces, &"dash")
	bursts.append({"position": origin, "radius": 28.0, "color": Color("75d6cb"), "born": tick, "expires": tick + 12})

func _execute_blink(run, hero, prof: ProfessionDefinition, origin: Vector2, dest: Vector2, dir: Vector2, tick: int, syn: Dictionary, tint: Color) -> void:
	_add_afterimage(origin, dir, tint, tick)
	_add_afterimage(origin.lerp(dest, 0.5), dir, tint, tick)
	hero.position = dest
	hero.knockback = Vector2.ZERO
	var radius: float = 48.0 * clampf(float(syn.reach_mult), 0.9, 1.5)
	var dmg: float = float(syn.damage) * (0.85 if dash_policy == &"phase_blink" else 1.05)
	if dash_policy == &"prism_blink":
		# Departure: Frost Nova; Arrival: Amber Ember Burst.
		for enemy in run.enemies:
			if enemy.health.dead: continue
			if enemy.position.distance_to(origin) <= radius:
				var push: Vector2 = origin.direction_to(enemy.position) if enemy.position != origin else Vector2.RIGHT
				run.queue_hit(enemy, dmg, push, 70.0, bool(syn.burn), true, &"frost", &"dash")
				if not enemy.resistant:
					enemy.statuses.slow_until = maxi(enemy.statuses.slow_until, tick + 150)
					enemy.statuses.slow_fraction = maxf(enemy.statuses.slow_fraction, 0.35)
			if enemy.position.distance_to(dest) <= radius:
				var push2: Vector2 = dest.direction_to(enemy.position) if enemy.position != dest else Vector2.RIGHT
				run.queue_hit(enemy, dmg, push2, 85.0, true, bool(syn.frost), &"burn", &"dash")
		bursts.append({"position": origin, "radius": radius, "color": Color("9ad9f0"), "born": tick, "expires": tick + 15})
		bursts.append({"position": dest, "radius": radius, "color": Color("f0b36b"), "born": tick, "expires": tick + 15})
	elif dash_policy == &"rift_blink":
		# Departure: Pulling Void Singularity; Arrival: Arcane Shockwave.
		MageBranchAttacks.create_zone(run, origin, dmg, tick, prof, true)
		for enemy in run.enemies:
			if enemy.health.dead: continue
			if enemy.position.distance_to(dest) <= radius:
				var push: Vector2 = dest.direction_to(enemy.position) if enemy.position != dest else Vector2.RIGHT
				run.queue_hit(enemy, dmg * 0.95, push, 85.0, bool(syn.burn), bool(syn.frost), &"heavy", &"dash")
		bursts.append({"position": origin, "radius": radius, "color": Color("a780ce"), "born": tick, "expires": tick + 16})
		bursts.append({"position": dest, "radius": radius, "color": Color("c6a6e8"), "born": tick, "expires": tick + 14})
	else:
		# Base Mage Phase Blink: arcane shockwave at departure & arrival.
		for pt in [origin, dest]:
			for enemy in run.enemies:
				if enemy.health.dead: continue
				if enemy.position.distance_to(pt) <= radius * 0.9:
					var push: Vector2 = pt.direction_to(enemy.position) if enemy.position != pt else Vector2.RIGHT
					run.queue_hit(enemy, dmg * 0.75, push, 75.0, bool(syn.burn), bool(syn.frost), &"homing", &"dash")
			bursts.append({"position": pt, "radius": radius * 0.9, "color": tint, "born": tick, "expires": tick + 14})

func _add_afterimage(pos: Vector2, dir: Vector2, tint: Color, tick: int) -> void:
	if afterimages.size() >= MAX_AFTERIMAGES:
		afterimages.pop_front()
	afterimages.append({"position": pos, "direction": dir, "color": tint, "born": tick, "expires": tick + 14})
