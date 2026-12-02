class_name AstralWheelService
extends RefCounted

signal wheel_updated
signal reel_locked(reel_index: int, modulating: bool)
signal number_matched(code: String, title: String, color: Color, duration_ticks: int)
signal limit_triggered(hero_id: StringName, title: String, color: Color, abyssal: bool, relic_name: String)
signal relic_collected(hero_id: StringName, title: String, summary: String, kind: StringName, color: Color, world_pos: Vector2)

const MAX_ACTIVE_PICKUPS: int = 12

var definition: AstralWheelDefinition
var owned_heroes: Array[StringName] = []
var rng: RandomNumberGenerator
var enabled: bool = true

var charge: float = 0.0
var momentum: float = 0.0
var last_kill_tick: int = -1000
var resonance_tier: String = "calm"

var state: String = "idle" # idle, spinning, lock_left, lock_right, modulating, lock_center, resolve
var state_started_tick: int = 0
var state_until_tick: int = 0
var cooldown_until_tick: int = 0
var abyssal_mode: bool = false
var force_abyssal_flag: bool = false

var target_portraits: Array[StringName] = [&"aren", &"lia", &"milo"]
var target_numbers: Array[int] = [7, 7, 7]
var display_portraits: Array[StringName] = [&"aren", &"lia", &"milo"]
var display_numbers: Array[int] = [1, 2, 3]
var locked: Array[bool] = [false, false, false]
var planned_modulating: bool = false
var planned_limit: bool = false

var active_buff: Dictionary = {} # {id, digit, code, title, color, until_tick, modifiers, regen_per_sec}
var regen_accum: float = 0.0
var relics: Array[StringName] = []
var relic_entries: Dictionary = {} # hero_id -> entry dict
var last_relic_heal_tick: int = 0
var limit_guard_until: int = -1

var spins_completed: int = 0
var limits_triggered: int = 0
var relics_collected_count: int = 0
var pickup_serial: int = 0

var last_banner_hero: StringName = &""
var last_banner_title: String = ""
var last_banner_sub: String = ""
var last_banner_color: Color = Color("f3dc9e")
var last_banner_born: int = -1000
var last_banner_until: int = -1

func _init(def: AstralWheelDefinition = null, pool: Array = [], stream: RandomNumberGenerator = null, is_enabled: bool = true) -> void:
	definition = def if def != null else AstralWheelDefinition.new()
	enabled = is_enabled
	rng = stream if stream != null else RandomNumberGenerator.new()
	owned_heroes = []
	for id_value in pool:
		var sn := StringName(id_value)
		if not owned_heroes.has(sn): owned_heroes.append(sn)
	if owned_heroes.is_empty():
		owned_heroes = [&"aren", &"lia", &"milo"]
	for i in range(3):
		var pick := owned_heroes[i % owned_heroes.size()]
		target_portraits[i] = pick
		display_portraits[i] = pick
		target_numbers[i] = (i + 1)
		display_numbers[i] = (i + 1)

func on_kill(tick: int) -> void:
	if not enabled: return
	charge = minf(definition.charge_cost * 2.0, charge + definition.charge_per_kill)
	momentum = minf(100.0, momentum + definition.momentum_per_kill)
	last_kill_tick = tick
	_refresh_resonance_tier()

func on_hero_hurt(tick: int) -> void:
	if not enabled: return
	momentum = minf(100.0, momentum + definition.momentum_per_hurt)
	last_kill_tick = maxi(last_kill_tick, tick - 120)
	_refresh_resonance_tier()

func _refresh_resonance_tier() -> void:
	if momentum >= definition.surging_threshold: resonance_tier = "surging"
	elif momentum >= definition.high_threshold: resonance_tier = "high"
	else: resonance_tier = "calm"

func simulate(run, tick: int) -> void:
	if not enabled or run == null or run.hero == null or run.hero.health.dead: return
	var dirty: bool = false
	# 1. Expire temporary buff & apply gentle buff regen on active ticks only.
	if not active_buff.is_empty():
		if tick >= int(active_buff.until_tick):
			active_buff = {}
			regen_accum = 0.0
			dirty = true
		elif float(active_buff.get("regen_per_sec", 0.0)) > 0.0:
			var heal_step: float = float(run.hero.health.maximum) * float(active_buff.regen_per_sec) / 60.0
			run.hero.health.heal(heal_step)
	# 2. Periodic Hero/Abyss Relic heal (e.g. Saint's Chalice / Brood Heart: 4% Max HP every 720 ticks / 12s).
	var heal_entry: Dictionary = {}
	for rid in relics:
		var candidate: Dictionary = relic_entries.get(rid, {})
		if String(candidate.get("relic_stat", "")) == "periodic_heal":
			heal_entry = candidate
			break
	if not heal_entry.is_empty() and tick > 0 and tick - last_relic_heal_tick >= 720:
		last_relic_heal_tick = tick
		var frac: float = float(heal_entry.get("relic_amount", 0.04))
		var before: float = run.hero.health.current
		run.hero.health.heal(run.hero.health.maximum * frac)
		var actual: float = run.hero.health.current - before
		if actual > 0.0:
			run.hero.activations += 1
			var healed = {"generation": run.generation, "tick": tick, "source_id": run.hero.actor_id, "is_companion": false, "activation_id": run.hero.activations, "request_id": run.request_id + 1, "actual_heal": actual, "source_position": Vector2(run.hero.position)}
			healed.make_read_only()
			run.branch_heal_applied.emit(healed)
	# 3. Combat charge trickle & momentum decay when enemies or boss are active.
	var has_hostiles: bool = not run.enemies.is_empty() or (run.boss_actor != null and not run.boss_actor.health.dead)
	if has_hostiles and state == "idle":
		charge = minf(definition.charge_cost * 2.0, charge + definition.combat_trickle_per_tick)
	if tick - last_kill_tick > definition.momentum_decay_delay_ticks and momentum > 0.0:
		momentum = maxf(0.0, momentum - definition.momentum_decay_per_tick)
		_refresh_resonance_tier()
	# 4. Collect nearby AstralPickups on the stage.
	_collect_pickups(run, tick)
	# 5. State machine progression.
	if state == "idle":
		if has_hostiles and charge >= definition.charge_cost and tick >= cooldown_until_tick:
			charge = maxf(0.0, charge - definition.charge_cost)
			_begin_spin(run, tick)
			dirty = true
	else:
		_cycle_unlocked_reels(tick)
		dirty = true
		if tick >= state_until_tick:
			_advance_state(run, tick)
	if dirty:
		wheel_updated.emit()

func _begin_spin(run, tick: int, forced_limit_hero: StringName = &"", forced_digit: int = 0, forced_abyssal: bool = false) -> void:
	var corruption_val: int = run.corruption.value if run != null and run.corruption != null else 0
	var abyssal_chance: float = 0.0
	if corruption_val >= definition.abyssal_corruption_high: abyssal_chance = definition.abyssal_chance_high
	elif corruption_val >= definition.abyssal_corruption_min: abyssal_chance = definition.abyssal_chance_min
	abyssal_mode = forced_abyssal or force_abyssal_flag or (abyssal_chance > 0.0 and rng.randf() < abyssal_chance)
	force_abyssal_flag = false
	var speed_scale: float = definition.abyssal_speed_scale if abyssal_mode else 1.0
	# Roll portrait outcome tier independently of owned roster size so unlocking heroes never nerfs odds.
	var mod_chance: float = clampf(float(definition.modulating_odds.get(resonance_tier, 0.16)) + (0.12 if abyssal_mode else 0.0), 0.0, 0.95)
	var lim_chance: float = clampf(float(definition.limit_conversion_odds.get(resonance_tier, 0.28)) + (0.10 if abyssal_mode else 0.0), 0.0, 0.95)
	var hero_id: StringName = run.hero.definition.id if run != null and run.hero != null else owned_heroes[0]
	if forced_limit_hero != &"":
		planned_modulating = true
		planned_limit = true
		target_portraits = [forced_limit_hero, forced_limit_hero, forced_limit_hero]
	else:
		planned_modulating = rng.randf() < mod_chance
		planned_limit = planned_modulating and (rng.randf() < lim_chance)
		if planned_modulating:
			var featured := _pick_featured_hero(hero_id)
			var center := featured if planned_limit else _pick_distinct_hero(featured)
			target_portraits = [featured, center, featured]
		else:
			var left_h := _pick_any_hero()
			var right_h := _pick_distinct_hero(left_h)
			var mid_h := _pick_any_hero()
			target_portraits = [left_h, mid_h, right_h]
	# Roll number reels (1..7).
	if forced_digit >= 1 and forced_digit <= 7:
		target_numbers = [forced_digit, forced_digit, forced_digit]
	else:
		var num_roll: float = rng.randf()
		var triple_p: float = definition.triple_number_chance + (0.08 if abyssal_mode else 0.0)
		if num_roll < triple_p:
			var d: int = _pick_triple_digit()
			target_numbers = [d, d, d]
		elif num_roll < triple_p + definition.lucky_seven_chance:
			var other: int = rng.randi_range(1, 6)
			var pattern: int = rng.randi_range(0, 2)
			if pattern == 0: target_numbers = [7, 7, other]
			elif pattern == 1: target_numbers = [7, other, 7]
			else: target_numbers = [other, 7, 7]
		else:
			var a: int = rng.randi_range(1, 7)
			var b: int = rng.randi_range(1, 7)
			var c: int = rng.randi_range(1, 7)
			if a == b and b == c: c = (c % 7) + 1
			if (1 if a == 7 else 0) + (1 if b == 7 else 0) + (1 if c == 7 else 0) >= 2:
				c = 1 if c == 7 else c
				if b == 7: b = 2
			target_numbers = [a, b, c]
	locked = [false, false, false]
	state = "spinning"
	state_started_tick = tick
	state_until_tick = tick + maxi(8, roundi(definition.spin_ticks * speed_scale))

func _pick_any_hero() -> StringName:
	return owned_heroes[rng.randi_range(0, owned_heroes.size() - 1)]

func _pick_featured_hero(active_hero: StringName) -> StringName:
	if owned_heroes.size() <= 1: return owned_heroes[0]
	if owned_heroes.has(active_hero) and rng.randf() < 0.35:
		return active_hero
	var others: Array[StringName] = []
	for h in owned_heroes:
		if h != active_hero: others.append(h)
	return others[rng.randi_range(0, others.size() - 1)]

func _pick_distinct_hero(exclude: StringName) -> StringName:
	if owned_heroes.size() <= 1: return owned_heroes[0]
	var candidates: Array[StringName] = []
	for h in owned_heroes:
		if h != exclude: candidates.append(h)
	return candidates[rng.randi_range(0, candidates.size() - 1)]

func _pick_triple_digit() -> int:
	# Slightly rarer 777 jackpot (~9% of triples), balanced 1..6.
	var r: float = rng.randf()
	if r < 0.11: return 7
	return rng.randi_range(1, 6)

func _cycle_unlocked_reels(tick: int) -> void:
	var step: int = 7 if state == "modulating" else (3 if abyssal_mode else 4)
	var phase: int = tick / step
	for i in range(3):
		if locked[i]:
			display_portraits[i] = target_portraits[i]
			display_numbers[i] = target_numbers[i]
		else:
			display_portraits[i] = owned_heroes[(phase + i * 2) % owned_heroes.size()]
			display_numbers[i] = ((phase + i * 3) % 7) + 1

func _advance_state(run, tick: int) -> void:
	var speed_scale: float = definition.abyssal_speed_scale if abyssal_mode else 1.0
	match state:
		"spinning":
			# Lock Left reel (index 0).
			locked[0] = true
			display_portraits[0] = target_portraits[0]
			display_numbers[0] = target_numbers[0]
			state = "lock_left"
			state_started_tick = tick
			state_until_tick = tick + maxi(6, roundi(definition.lock_ticks * speed_scale))
			reel_locked.emit(0, false)
		"lock_left":
			# Lock Right reel (index 2) — classic Crisis Core Left -> Right -> Center order!
			locked[2] = true
			display_portraits[2] = target_portraits[2]
			display_numbers[2] = target_numbers[2]
			var is_mod: bool = target_portraits[0] == target_portraits[2]
			state = "modulating" if is_mod else "lock_right"
			state_started_tick = tick
			var wait: int = definition.modulating_ticks if is_mod else definition.lock_ticks
			state_until_tick = tick + maxi(8, roundi(wait * speed_scale))
			reel_locked.emit(2, is_mod)
		"lock_right", "modulating":
			# Lock Center reel (index 1) and resolve payoffs!
			locked[1] = true
			display_portraits[1] = target_portraits[1]
			display_numbers[1] = target_numbers[1]
			reel_locked.emit(1, false)
			_resolve_spin(run, tick)
			state = "resolve"
			state_started_tick = tick
			state_until_tick = tick + definition.resolve_ticks
		"resolve":
			state = "idle"
			abyssal_mode = false
			state_started_tick = tick
			cooldown_until_tick = tick + definition.cooldown_ticks

func _resolve_spin(run, tick: int) -> void:
	spins_completed += 1
	var power_mult: float = definition.abyssal_power_multiplier if abyssal_mode else 1.0
	# 1. Resolve Number Matches.
	var n0: int = target_numbers[0]
	var n1: int = target_numbers[1]
	var n2: int = target_numbers[2]
	if n0 == n1 and n1 == n2:
		_apply_triple_number(run, n0, tick, power_mult)
	else:
		var sevens: int = (1 if n0 == 7 else 0) + (1 if n1 == 7 else 0) + (1 if n2 == 7 else 0)
		if sevens == 2:
			_apply_lucky_seven(run, tick, power_mult)
	# 2. Resolve 3-Portrait Limit Break + Physical Relic / Supply Drop.
	if target_portraits[0] == target_portraits[1] and target_portraits[1] == target_portraits[2]:
		var matched_hero: StringName = target_portraits[0]
		var entry: Dictionary = definition.hero_entry(matched_hero)
		if not entry.is_empty():
			limits_triggered += 1
			AstralLimitExecutor.execute(run, matched_hero, entry, tick, power_mult)
			var dropped_label: String = _drop_hero_reward(run, matched_hero, entry, tick)
			var accent := Color(String(entry.get("accent_hex", "f3dc9e")))
			if abyssal_mode: accent = Color("c6a6e8")
			var title := String(entry.get("limit_title", "LIMIT BREAK"))
			last_banner_hero = matched_hero
			last_banner_title = title
			last_banner_sub = dropped_label
			last_banner_color = accent
			last_banner_born = tick
			last_banner_until = tick + 115
			limit_triggered.emit(matched_hero, title, accent, abyssal_mode, dropped_label)

func _apply_triple_number(run, digit: int, tick: int, power_mult: float) -> void:
	var entry: Dictionary = definition.number_buff(digit)
	if entry.is_empty(): return
	var duration: int = roundi(int(entry.duration_ticks) * power_mult)
	var color := Color(String(entry.color_hex))
	var mods: Dictionary = {}
	for key in ["damage_mult", "frequency_mult", "speed_mult", "reach_mult", "knockback_mult", "pickup_mult", "incoming_mult", "invincible"]:
		if entry.has(key): mods[key] = entry[key]
	if abyssal_mode and mods.has("damage_mult"):
		mods["damage_mult"] = 1.0 + (float(mods["damage_mult"]) - 1.0) * 1.25
	active_buff = {
		"id": String(entry.id),
		"digit": digit,
		"code": "%d%d%d" % [digit, digit, digit],
		"title": String(entry.title),
		"color": color,
		"until_tick": tick + duration,
		"modifiers": mods,
		"regen_per_sec": float(entry.get("regen_per_sec", 0.0))
	}
	if float(entry.get("heal_fraction", 0.0)) > 0.0 and run != null and run.hero != null:
		run.hero.health.heal(run.hero.health.maximum * float(entry.heal_fraction))
	if float(entry.get("shockwave_scale", 0.0)) > 0.0 and run != null:
		AstralLimitExecutor.execute_void_shockwave(run, tick, float(entry.shockwave_scale) * power_mult, float(entry.get("shockwave_radius", 96.0)), color)
	if bool(entry.get("drop_magnet", false)) and run != null:
		_spawn_pickup(run, &"magnet", &"", "ASTRAL MAGNET", "PULL ALL XP", Color("7ed4e6"), tick)
	number_matched.emit(active_buff.code, active_buff.title, color, duration)

func _apply_lucky_seven(run, tick: int, power_mult: float) -> void:
	var duration: int = roundi(480 * power_mult)
	var color := Color("f3dc9e")
	if run != null and run.hero != null:
		run.hero.health.heal(run.hero.health.maximum * 0.08)
	# Don't downgrade an active 777 Invincibility buff!
	if not active_buff.is_empty() and int(active_buff.get("digit", 0)) == 7 and tick < int(active_buff.get("until_tick", -1)):
		active_buff["until_tick"] = maxi(int(active_buff.until_tick), tick + 180)
	else:
		active_buff = {
			"id": "lucky_seven",
			"digit": 77,
			"code": "77*",
			"title": "LUCKY SEVEN",
			"color": color,
			"until_tick": tick + duration,
			"modifiers": {"damage_mult": 1.2, "frequency_mult": 1.15},
			"regen_per_sec": 0.0
		}
	number_matched.emit("77*", "LUCKY SEVEN", color, duration)

func _drop_hero_reward(run, hero_id: StringName, entry: Dictionary, tick: int) -> String:
	if run == null: return ""
	var already_has: bool = relics.has(hero_id) or _has_ground_relic(run, hero_id)
	if not already_has:
		var relic_name := String(entry.get("relic_name", "Hero Relic"))
		var summary := String(entry.get("relic_summary", ""))
		var accent := Color(String(entry.get("accent_hex", "f3dc9e")))
		_spawn_pickup(run, &"relic", hero_id, relic_name, summary, accent, tick)
		return "DROPPED: " + relic_name.to_upper()
	# Upgrade repeat hits into a Supply Orb!
	var gem_count: int = 0
	for child in run.pickups.get_children():
		if not child.collected and not (child is AstralPickup): gem_count += 1
	if gem_count >= 5:
		_spawn_pickup(run, &"magnet", hero_id, "ASTRAL MAGNET", "PULL ALL XP", Color("7ed4e6"), tick)
		return "DROPPED: ASTRAL MAGNET"
	_spawn_pickup(run, &"elixir", hero_id, "SANCTUARY ELIXIR", "+25% HP +10 COINS", Color("a9e8d2"), tick)
	return "DROPPED: ELIXIR ORB"

func _has_ground_relic(run, hero_id: StringName) -> bool:
	if run == null or run.pickups == null: return false
	for child in run.pickups.get_children():
		if child is AstralPickup and not child.collected and child.kind == &"relic" and child.hero_id == hero_id:
			return true
	return false

func _spawn_pickup(run, kind: StringName, hero_id: StringName, title: String, summary: String, accent: Color, tick: int) -> AstralPickup:
	if run == null or run.pickups == null: return null
	# Enforce bounded count of AstralPickups on stage.
	var existing: Array = []
	for child in run.pickups.get_children():
		if child is AstralPickup and not child.collected: existing.append(child)
	while existing.size() >= MAX_ACTIVE_PICKUPS:
		var oldest = existing.pop_front()
		oldest.collected = true
		oldest.queue_free()
	pickup_serial += 1
	var angle: float = rng.randf() * TAU
	var dist: float = rng.randf_range(36.0, 52.0)
	var target_pos: Vector2 = (run.hero.position + Vector2.from_angle(angle) * dist).clamp(Vector2(28, 28), Vector2(932, 512))
	var pickup: AstralPickup = run.catalog.scene("astral_pickup").instantiate()
	pickup.pickup_id = pickup_serial
	pickup.kind = kind
	pickup.hero_id = hero_id
	pickup.title = title
	pickup.summary = summary
	pickup.accent = accent
	pickup.born_tick = tick
	pickup.run = run
	pickup.position = target_pos.round()
	run.pickups.add_child(pickup)
	return pickup

func _collect_pickups(run, tick: int) -> void:
	if run == null or run.pickups == null: return
	var radius: float = maxf(run.hero.stats.pickup_radius, 28.0)
	for child in run.pickups.get_children():
		if not (child is AstralPickup) or child.collected: continue
		if run.hero.position.distance_to(child.position) <= radius:
			child.collected = true
			var world_pos := Vector2(child.position)
			if child.kind == &"relic":
				if not relics.has(child.hero_id):
					var entry := definition.hero_entry(child.hero_id)
					if not entry.is_empty():
						relics.append(child.hero_id)
						relic_entries[child.hero_id] = entry
						relics_collected_count += 1
						if String(entry.get("relic_stat", "")) == "periodic_heal": last_relic_heal_tick = tick
			elif child.kind == &"magnet":
				relics_collected_count += 1
				var xp_mult: float = stat_modifiers(tick).xp_mult
				for gem in run.pickups.get_children():
					if gem is AstralPickup or gem.collected: continue
					gem.collected = true
					run.coins += gem.coins
					run.progression.collect_xp(gem.pickup_id, roundi(gem.value * xp_mult))
					run.xp_collected.emit(Vector2(gem.position), gem.value)
					gem.queue_free()
			elif child.kind == &"elixir":
				relics_collected_count += 1
				run.hero.health.heal(run.hero.health.maximum * 0.25)
				run.coins += 10
			relic_collected.emit(child.hero_id, child.title, child.summary, child.kind, child.accent, world_pos)
			child.queue_free()
			wheel_updated.emit()

func stat_modifiers(tick: int) -> Dictionary:
	var result := {
		"damage_mult": 1.0,
		"frequency_mult": 1.0,
		"speed_mult": 1.0,
		"reach_mult": 1.0,
		"knockback_mult": 1.0,
		"pickup_mult": 1.0,
		"incoming_mult": 1.0,
		"flat_defense": 0.0,
		"xp_mult": 1.0,
		"invincible": false,
		"grant_frost": false
	}
	if not enabled: return result
	# Apply active number buff.
	if not active_buff.is_empty() and tick < int(active_buff.get("until_tick", -1)):
		var mods: Dictionary = active_buff.get("modifiers", {})
		for key in ["damage_mult", "frequency_mult", "speed_mult", "reach_mult", "knockback_mult", "pickup_mult", "incoming_mult"]:
			if mods.has(key): result[key] = float(result[key]) * float(mods[key])
		if bool(mods.get("invincible", false)): result["invincible"] = true
	if tick < limit_guard_until:
		result["incoming_mult"] = float(result["incoming_mult"]) * 0.65
	# Apply collected run-long Hero Relics.
	for hero_id in relics:
		var entry: Dictionary = relic_entries.get(hero_id, {})
		var stat: String = String(entry.get("relic_stat", ""))
		var amt: float = float(entry.get("relic_amount", 0.0))
		match stat:
			"damage_pct":
				result["damage_mult"] *= (1.0 + amt)
			"speed_freq_pct":
				result["speed_mult"] *= (1.0 + amt)
				result["frequency_mult"] *= (1.0 + amt)
			"frequency_pct":
				result["frequency_mult"] *= (1.0 + amt)
			"guard":
				result["flat_defense"] += 4.0
				result["incoming_mult"] *= (1.0 - amt)
			"reach_frost":
				result["reach_mult"] *= (1.0 + amt)
				result["grant_frost"] = true
			"pickup_xp":
				result["pickup_mult"] *= (1.0 + amt)
				result["xp_mult"] *= 1.15
	return result

func buff_remaining_ticks(tick: int) -> int:
	if active_buff.is_empty(): return 0
	return maxi(0, int(active_buff.get("until_tick", 0)) - tick)

# --- Sandbox / Debug helpers ---
func force_spin(run) -> void:
	if not enabled or run == null: return
	charge = 0.0
	_begin_spin(run, run.clock.tick)
	wheel_updated.emit()

func force_limit_break(run, hero_id: StringName) -> void:
	if not enabled or run == null: return
	var chosen := hero_id if not definition.hero_entry(hero_id).is_empty() else owned_heroes[0]
	charge = 0.0
	_begin_spin(run, run.clock.tick, chosen, 0, false)
	wheel_updated.emit()

func force_jackpot(run) -> void:
	if not enabled or run == null: return
	charge = 0.0
	_begin_spin(run, run.clock.tick, &"", 7, false)
	wheel_updated.emit()

func force_abyssal_spin(run) -> void:
	if not enabled or run == null: return
	charge = 0.0
	_begin_spin(run, run.clock.tick, &"", 0, true)
	wheel_updated.emit()

func spawn_hero_relic(run, hero_id: StringName) -> AstralPickup:
	if not enabled or run == null: return null
	var entry := definition.hero_entry(hero_id)
	if entry.is_empty(): entry = definition.hero_entry(owned_heroes[0])
	var chosen := StringName(entry.hero_id)
	return _spawn_pickup(run, &"relic", chosen, String(entry.relic_name), String(entry.relic_summary), Color(String(entry.accent_hex)), run.clock.tick)
