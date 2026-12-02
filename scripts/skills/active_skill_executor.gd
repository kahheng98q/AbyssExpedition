class_name ActiveSkillExecutor
extends RefCounted

signal skill_triggered(skill_id: StringName, mastery: bool, tick: int)

const MAX_GLAIVES := 12
const MAX_PYRES := 8
const MAX_METEORS := 12
const MAX_LIGHTNING_VFX := 8
const MAX_NOVA_VFX := 8
const MAX_BURST_VFX := 14

var cooldown_until: Dictionary = {}
var cooldown_total: Dictionary = {}
var orbit_angle: float = 0.0
var orbit_hit_cd: Dictionary = {} # actor_id -> next_allowed_tick
var orbit_surge_until: int = -100
var orbit_blades: Array[Dictionary] = []

var active_glaives: Array[Dictionary] = []
var active_pyres: Array[Dictionary] = []
var pending_meteors: Array[Dictionary] = []
var active_lightning_arcs: Array[Dictionary] = []
var active_novas: Array[Dictionary] = []
var active_bursts: Array[Dictionary] = []

var activations: int = 0
var rng: RandomNumberGenerator

func _init(stream: RandomNumberGenerator = null) -> void:
	rng = stream if stream != null else RandomNumberGenerator.new()

func on_skill_changed(run, skill_id: StringName) -> void:
	if run == null: return
	# Make newly acquired skills fire quickly so players feel immediate payoff.
	var tick: int = run.clock.tick
	if not cooldown_until.has(skill_id):
		cooldown_until[skill_id] = tick + 12
		cooldown_total[skill_id] = 12

func reset_cooldowns(tick: int) -> void:
	for id_value in cooldown_until.keys():
		cooldown_until[id_value] = tick
		cooldown_total[id_value] = 1

func cooldown_fraction(skill_id: StringName, tick: int) -> float:
	var ready_at: int = int(cooldown_until.get(skill_id, tick))
	if tick >= ready_at: return 0.0
	var total: int = maxi(1, int(cooldown_total.get(skill_id, 1)))
	return clampf(float(ready_at - tick) / float(total), 0.0, 1.0)

func synergy_stats(run, tick: int) -> Dictionary:
	var hero = run.hero
	var mods: Dictionary = run.astral_wheel.stat_modifiers(tick) if (run.astral_wheel != null) else {"damage_mult": 1.0, "frequency_mult": 1.0, "reach_mult": 1.0, "grant_frost": false}
	var damage_base: float = hero.stats.damage * float(mods.get("damage_mult", 1.0))
	var haste_raw: float = (hero.stats.frequency / maxf(0.1, hero.starting_stats.frequency)) * float(mods.get("frequency_mult", 1.0))
	var haste: float = clampf(haste_raw, 0.5, 2.5)
	var reach_raw: float = (hero.stats.reach / maxf(1.0, hero.starting_stats.reach)) * float(mods.get("reach_mult", 1.0))
	var reach_mult: float = clampf(reach_raw, 0.75, 2.2)
	return {
		"damage": damage_base,
		"haste": haste,
		"reach_mult": reach_mult,
		"burn": run.progression.has(&"ember_touch"),
		"frost": run.progression.has(&"frost_mark") or bool(mods.get("grant_frost", false)),
	}

func effective_cooldown(base_ticks: int, haste: float) -> int:
	return maxi(18, roundi(float(base_ticks) / maxf(0.5, haste)))

func simulate(run, tick: int) -> void:
	if run == null or run.hero == null or run.hero.health.dead:
		orbit_blades.clear()
		return
	var syn := synergy_stats(run, tick)
	_prune_vfx(tick)
	_simulate_orbit(run, tick, syn)
	_simulate_glaives(run, tick, syn)
	_simulate_pyres(run, tick, syn)
	_simulate_meteors(run, tick, syn)
	for skill_id in run.progression.equipped_skills:
		if not run.catalog.active_skills.has(skill_id): continue
		var def: ActiveSkillDefinition = run.catalog.active_skills[skill_id]
		var rank: int = run.progression.skill_rank(skill_id)
		if rank <= 0: continue
		if def.behavior_kind == &"orbit":
			# Rank 5 Mastery: Aegis Surge periodic outward expansion.
			if rank >= 5 and tick >= int(cooldown_until.get(skill_id, 0)):
				var cd: int = effective_cooldown(def.cooldown_for(rank), syn.haste)
				cooldown_until[skill_id] = tick + cd
				cooldown_total[skill_id] = cd
				orbit_surge_until = tick + def.duration_ticks
				activations += 1
				skill_triggered.emit(skill_id, true, tick)
			continue
		if tick < int(cooldown_until.get(skill_id, 0)): continue
		var fired := false
		match def.behavior_kind:
			&"chain": fired = _trigger_storm_chain(run, def, rank, tick, syn)
			&"nova": fired = _trigger_glacial_ring(run, def, rank, tick, syn)
			&"meteor": fired = _trigger_astral_meteors(run, def, rank, tick, syn)
			&"glaive": fired = _trigger_tide_glaive(run, def, rank, tick, syn)
			&"pyre": fired = _trigger_cinder_pyre(run, def, rank, tick, syn)
		if fired:
			var cd: int = effective_cooldown(def.cooldown_for(rank), syn.haste)
			cooldown_until[skill_id] = tick + cd
			cooldown_total[skill_id] = cd
			activations += 1
			skill_triggered.emit(skill_id, rank >= 5, tick)

func on_enemy_killed(run, enemy, tick: int) -> void:
	if run == null or enemy == null or run.hero == null or run.hero.health.dead: return
	var rank: int = run.progression.skill_rank(&"cinder_pyre")
	if rank < 5 or active_pyres.is_empty(): return
	var inside := false
	for pyre in active_pyres:
		if not pyre.get("wildfire", false): continue
		if enemy.position.distance_to(pyre.position) <= float(pyre.radius) + 8.0:
			inside = true
			break
	if not inside: return
	var syn := synergy_stats(run, tick)
	var def: ActiveSkillDefinition = run.catalog.active_skills[&"cinder_pyre"]
	var blast_radius: float = 36.0 * float(syn.reach_mult)
	var blast_damage: float = float(syn.damage) * def.damage_scale_for(rank) * 1.65
	for foe in run.enemies:
		if foe == enemy or foe.health.dead: continue
		if foe.position.distance_to(enemy.position) <= blast_radius:
			var push: Vector2 = enemy.position.direction_to(foe.position) if foe.position != enemy.position else Vector2.RIGHT
			run.queue_hit(foe, blast_damage, push, 55.0, true, bool(syn.frost), &"burn", &"cinder_pyre")
	_push_burst({"position": enemy.position, "radius": blast_radius, "color": Color("f0b36b"), "born": tick, "expires": tick + 14, "kind": &"wildfire"})

func _simulate_orbit(run, tick: int, syn: Dictionary) -> void:
	orbit_blades.clear()
	var rank: int = run.progression.skill_rank(&"runeblade_orbit")
	if rank <= 0 or not run.catalog.active_skills.has(&"runeblade_orbit"): return
	var def: ActiveSkillDefinition = run.catalog.active_skills[&"runeblade_orbit"]
	var count: int = def.count_for(rank)
	var base_radius: float = def.radius_for(rank) * float(syn.reach_mult)
	var surging: bool = tick < orbit_surge_until
	var radius: float = base_radius * (1.45 if surging else 1.0)
	var angular_speed: float = (0.068 + 0.008 * float(rank)) * minf(1.6, float(syn.haste))
	orbit_angle = fmod(orbit_angle + angular_speed, TAU)
	var dmg: float = float(syn.damage) * def.damage_scale_for(rank) * (1.25 if surging else 1.0)
	var hit_radius: float = 16.0 if not surging else 20.0
	var hero_pos: Vector2 = run.hero.position
	for i in range(count):
		var angle: float = orbit_angle + TAU * float(i) / float(count)
		var pos: Vector2 = hero_pos + Vector2.from_angle(angle) * radius
		orbit_blades.append({"position": pos, "angle": angle + PI * 0.5, "surging": surging})
		for enemy in run.enemies:
			if enemy.health.dead: continue
			if int(orbit_hit_cd.get(enemy.actor_id, -100)) > tick: continue
			if enemy.position.distance_to(pos) <= hit_radius:
				orbit_hit_cd[enemy.actor_id] = tick + 22
				var push: Vector2 = hero_pos.direction_to(enemy.position) if enemy.position != hero_pos else Vector2.from_angle(angle)
				run.queue_hit(enemy, dmg, push, 48.0, bool(syn.burn), bool(syn.frost), &"heavy" if surging else &"arc", &"runeblade_orbit")
	# Prune stale hit-cd entries periodically.
	if tick % 120 == 0:
		for key in orbit_hit_cd.keys():
			if int(orbit_hit_cd[key]) <= tick: orbit_hit_cd.erase(key)

func _trigger_storm_chain(run, def: ActiveSkillDefinition, rank: int, tick: int, syn: Dictionary) -> bool:
	var jump_range: float = def.radius_for(rank) * float(syn.reach_mult)
	var first = TargetingService.nearest(run.hero.position, jump_range * 1.45, run.enemies)
	if first == null: return false
	var jumps: int = def.count_for(rank)
	var dmg: float = float(syn.damage) * def.damage_scale_for(rank)
	var visited: Dictionary = {}
	var points: PackedVector2Array = PackedVector2Array([run.hero.position + Vector2(0, -16)])
	var current = first
	var last_pos: Vector2 = first.position
	for step in range(jumps):
		if current == null: break
		visited[current.actor_id] = true
		points.append(current.position + Vector2(0, -10))
		last_pos = current.position
		var falloff: float = maxf(0.65, 1.0 - 0.06 * float(step))
		var push: Vector2 = run.hero.position.direction_to(current.position) if current.position != run.hero.position else Vector2.RIGHT
		run.queue_hit(current, dmg * falloff, push, 26.0, bool(syn.burn), bool(syn.frost), &"homing", &"storm_chain")
		# Find next closest unvisited enemy within jump_range.
		var next_target = null
		var best_dist: float = jump_range * jump_range
		for foe in run.enemies:
			if foe.health.dead or visited.has(foe.actor_id): continue
			var d2: float = current.position.distance_squared_to(foe.position)
			if d2 <= best_dist:
				best_dist = d2
				next_target = foe
		current = next_target
	if active_lightning_arcs.size() >= MAX_LIGHTNING_VFX:
		active_lightning_arcs.pop_front()
	active_lightning_arcs.append({"points": points, "born": tick, "expires": tick + def.duration_ticks, "mastery": rank >= 5})
	# Rank 5 Mastery: Thunderclap AoE shockwave on final target.
	if rank >= 5:
		var clap_radius: float = 48.0 * float(syn.reach_mult)
		var clap_damage: float = dmg * 0.90
		for foe in run.enemies:
			if foe.health.dead: continue
			if foe.position.distance_to(last_pos) <= clap_radius:
				var push: Vector2 = last_pos.direction_to(foe.position) if foe.position != last_pos else Vector2.RIGHT
				run.queue_hit(foe, clap_damage, push, 75.0, bool(syn.burn), bool(syn.frost), &"heavy", &"storm_chain")
		_push_burst({"position": last_pos, "radius": clap_radius, "color": Color("b8e4ff"), "born": tick, "expires": tick + 16, "kind": &"thunderclap"})
	return true

func _trigger_glacial_ring(run, def: ActiveSkillDefinition, rank: int, tick: int, syn: Dictionary) -> bool:
	var radius: float = def.radius_for(rank) * float(syn.reach_mult)
	var nearest = TargetingService.nearest(run.hero.position, radius * 1.25, run.enemies)
	if nearest == null: return false
	var dmg: float = float(syn.damage) * def.damage_scale_for(rank)
	var slow_frac: float = 0.25 + 0.025 * float(rank)
	var hero_pos: Vector2 = run.hero.position
	for enemy in run.enemies:
		if enemy.health.dead: continue
		if enemy.position.distance_to(hero_pos) <= radius:
			var push: Vector2 = hero_pos.direction_to(enemy.position) if enemy.position != hero_pos else Vector2.RIGHT
			run.queue_hit(enemy, dmg, push, 68.0, bool(syn.burn), true, &"frost", &"glacial_ring")
			if not enemy.resistant:
				enemy.statuses.slow_until = maxi(enemy.statuses.slow_until, tick + def.duration_ticks)
				enemy.statuses.slow_fraction = maxf(enemy.statuses.slow_fraction, slow_frac)
	if active_novas.size() >= MAX_NOVA_VFX:
		active_novas.pop_front()
	active_novas.append({"position": hero_pos, "radius": radius, "born": tick, "expires": tick + 18, "color": Color("9ad9f0"), "mastery": rank >= 5})
	# Rank 5 Mastery: Shatter Volley launches 8 radial piercing frost shards.
	if rank >= 5:
		var shard_count: int = def.count_for(rank)
		var shard_dmg: float = dmg * 0.58
		for i in range(shard_count):
			var dir: Vector2 = Vector2.from_angle(TAU * float(i) / float(shard_count))
			_spawn_skill_shot(run, hero_pos + dir * 10.0, dir, shard_dmg, 240.0, radius * 1.5, tick + 42, 3, false, bool(syn.burn), true, &"frost", 0, &"glacial_ring")
	return true

func _trigger_astral_meteors(run, def: ActiveSkillDefinition, rank: int, tick: int, syn: Dictionary) -> bool:
	var search_radius: float = 215.0 * float(syn.reach_mult)
	var candidates := _sorted_enemies(run.hero.position, search_radius, run.enemies)
	if candidates.is_empty(): return false
	var count: int = def.count_for(rank)
	var blast_radius: float = def.radius_for(rank) * float(syn.reach_mult)
	var dmg: float = float(syn.damage) * def.damage_scale_for(rank)
	for i in range(count):
		if pending_meteors.size() >= MAX_METEORS: break
		var target = candidates[i % candidates.size()]
		var jitter := Vector2.ZERO if i < candidates.size() else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(16.0, 34.0)
		var impact_pos: Vector2 = (target.position + jitter).clamp(Vector2(20, 20), Vector2(940, 520))
		var delay: int = 22 + i * 7
		pending_meteors.append({
			"position": impact_pos,
			"radius": blast_radius,
			"damage": dmg,
			"born": tick,
			"due": tick + delay,
			"burn": bool(syn.burn),
			"frost": bool(syn.frost),
			"mastery": rank >= 5,
			"duration": def.duration_ticks,
		})
	return true

func _simulate_meteors(run, tick: int, syn: Dictionary) -> void:
	for meteor in pending_meteors.duplicate():
		if tick < int(meteor.due): continue
		var pos: Vector2 = meteor.position
		var radius: float = float(meteor.radius)
		for enemy in run.enemies:
			if enemy.health.dead: continue
			if enemy.position.distance_to(pos) <= radius:
				var push: Vector2 = pos.direction_to(enemy.position) if enemy.position != pos else Vector2.RIGHT
				run.queue_hit(enemy, float(meteor.damage), push, 85.0, bool(meteor.burn), bool(meteor.frost), &"heavy", &"astral_meteors")
		_push_burst({"position": pos, "radius": radius, "color": Color("f0d48a"), "born": tick, "expires": tick + 16, "kind": &"meteor"})
		# Rank 5 Mastery: Constellation leaves a golden starfire scorch ring.
		if bool(meteor.mastery) and active_pyres.size() < MAX_PYRES:
			active_pyres.append({
				"position": pos,
				"radius": radius * 0.85,
				"damage": float(meteor.damage) * 0.28,
				"born": tick,
				"expires": tick + int(meteor.duration),
				"next_tick": tick + 24,
				"period": 24,
				"burn": bool(syn.burn),
				"frost": bool(syn.frost),
				"wildfire": false,
				"style": &"starfire",
				"source": &"astral_meteors",
			})
		pending_meteors.erase(meteor)

func _trigger_tide_glaive(run, def: ActiveSkillDefinition, rank: int, tick: int, syn: Dictionary) -> bool:
	var max_dist: float = def.radius_for(rank) * float(syn.reach_mult)
	var nearest = TargetingService.nearest(run.hero.position, max_dist * 1.4, run.enemies)
	if nearest == null: return false
	var base_dir: Vector2 = run.hero.position.direction_to(nearest.position)
	var count: int = def.count_for(rank)
	var dmg: float = float(syn.damage) * def.damage_scale_for(rank)
	var spread_deg: float = 24.0
	for i in range(count):
		if active_glaives.size() >= MAX_GLAIVES: break
		var offset_deg: float = 0.0 if count == 1 else ((float(i) - float(count - 1) * 0.5) * spread_deg)
		var dir: Vector2 = base_dir.rotated(deg_to_rad(offset_deg))
		active_glaives.append({
			"origin": run.hero.position,
			"position": run.hero.position + dir * 10.0,
			"apex": (run.hero.position + dir * max_dist).clamp(Vector2(16, 16), Vector2(944, 524)),
			"phase": "out", # out -> hover (R5) -> back
			"age": 0,
			"out_ticks": 22,
			"hover_ticks": def.duration_ticks if rank >= 5 else 0,
			"return_ticks": 22,
			"damage": dmg,
			"radius": 18.0 * clampf(float(syn.reach_mult), 0.9, 1.4),
			"angle": 0.0,
			"hit_ids": {},
			"burn": bool(syn.burn),
			"frost": bool(syn.frost),
			"mastery": rank >= 5,
		})
	return true

func _simulate_glaives(run, tick: int, _syn: Dictionary) -> void:
	for glaive in active_glaives.duplicate():
		glaive.age = int(glaive.age) + 1
		glaive.angle = fmod(float(glaive.angle) + 0.42, TAU)
		var phase: String = String(glaive.phase)
		if phase == "out":
			var t: float = clampf(float(glaive.age) / float(glaive.out_ticks), 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
			glaive.position = (glaive.origin as Vector2).lerp(glaive.apex as Vector2, ease_t)
			if glaive.age >= int(glaive.out_ticks):
				glaive.age = 0
				glaive.hit_ids = {}
				glaive.phase = "hover" if int(glaive.hover_ticks) > 0 else "back"
		elif phase == "hover":
			glaive.position = glaive.apex
			if int(glaive.age) % 12 == 0:
				glaive.hit_ids = {}
			if glaive.age >= int(glaive.hover_ticks):
				glaive.age = 0
				glaive.hit_ids = {}
				glaive.phase = "back"
		else:
			var t: float = clampf(float(glaive.age) / float(glaive.return_ticks), 0.0, 1.0)
			var ease_t: float = t * t
			glaive.position = (glaive.apex as Vector2).lerp(run.hero.position, ease_t)
			if glaive.age >= int(glaive.return_ticks) or (glaive.position as Vector2).distance_to(run.hero.position) <= 12.0:
				active_glaives.erase(glaive)
				continue
		var pos: Vector2 = glaive.position
		var hit_r: float = float(glaive.radius)
		var hit_dmg: float = float(glaive.damage) * (0.55 if phase == "hover" else 1.0)
		for enemy in run.enemies:
			if enemy.health.dead or glaive.hit_ids.has(enemy.actor_id): continue
			if enemy.position.distance_to(pos) <= hit_r:
				glaive.hit_ids[enemy.actor_id] = true
				var push: Vector2 = pos.direction_to(enemy.position) if enemy.position != pos else Vector2.RIGHT
				run.queue_hit(enemy, hit_dmg, push, 35.0, bool(glaive.burn), bool(glaive.frost), &"pierce", &"tide_glaive")

func _trigger_cinder_pyre(run, def: ActiveSkillDefinition, rank: int, tick: int, syn: Dictionary) -> bool:
	var search_radius: float = 185.0 * float(syn.reach_mult)
	var candidates := _sorted_enemies(run.hero.position, search_radius, run.enemies)
	if candidates.is_empty(): return false
	var count: int = def.count_for(rank)
	var zone_radius: float = def.radius_for(rank) * float(syn.reach_mult)
	var tick_dmg: float = float(syn.damage) * def.damage_scale_for(rank)
	var chosen: Array[Vector2] = []
	for enemy in candidates:
		if chosen.size() >= count: break
		var too_close := false
		for pt in chosen:
			if pt.distance_to(enemy.position) < zone_radius * 0.9:
				too_close = true
				break
		if not too_close:
			chosen.append(enemy.position)
	if chosen.is_empty():
		chosen.append(candidates[0].position)
	for pos in chosen:
		if active_pyres.size() >= MAX_PYRES:
			active_pyres.pop_front()
		active_pyres.append({
			"position": pos.clamp(Vector2(20, 20), Vector2(940, 520)),
			"radius": zone_radius,
			"damage": tick_dmg,
			"born": tick,
			"expires": tick + def.duration_ticks,
			"next_tick": tick + 15,
			"period": 30,
			"burn": true,
			"frost": bool(syn.frost),
			"wildfire": rank >= 5,
			"style": &"pyre",
		})
	return true

func _simulate_pyres(run, tick: int, _syn: Dictionary) -> void:
	for pyre in active_pyres.duplicate():
		if tick >= int(pyre.expires):
			active_pyres.erase(pyre)
			continue
		if tick < int(pyre.next_tick): continue
		pyre.next_tick = tick + int(pyre.period)
		var pos: Vector2 = pyre.position
		var radius: float = float(pyre.radius)
		for enemy in run.enemies:
			if enemy.health.dead: continue
			if enemy.position.distance_to(pos) <= radius:
				run.queue_hit(enemy, float(pyre.damage), Vector2.ZERO, 0.0, bool(pyre.burn), bool(pyre.frost), &"burn", pyre.get("source", &"cinder_pyre"))

func _prune_vfx(tick: int) -> void:
	for arr in [active_lightning_arcs, active_novas, active_bursts]:
		for item in arr.duplicate():
			if tick >= int(item.expires): arr.erase(item)

func _push_burst(burst: Dictionary) -> void:
	if active_bursts.size() >= MAX_BURST_VFX:
		active_bursts.pop_front()
	active_bursts.append(burst)

static func _spawn_skill_shot(run, origin: Vector2, direction: Vector2, damage: float, speed: float, reach: float, expires: int, hit_limit: int, homing: bool, burn: bool, frost: bool, hit_tag: StringName, bounces: int = 0, hit_source: StringName = &"") -> void:
	var shot = run.catalog.scene("projectile").instantiate()
	shot.run = run
	shot.position = origin
	shot.direction = direction
	shot.is_companion = false
	shot.speed = speed
	shot.damage = damage
	shot.reach = reach
	shot.target_id = -1
	shot.homing = homing
	shot.expires = expires
	shot.knockback = 42.0
	shot.burn = burn
	shot.frost = frost
	shot.profession = run.hero.profession
	shot.hit_limit = hit_limit
	shot.bounces = bounces
	shot.hit_tag = hit_tag
	shot.hit_source = hit_source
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
