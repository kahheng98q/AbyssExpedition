class_name UpgradeOfferService
extends RefCounted

static func eligible(catalog: Dictionary, stacks: Dictionary, capabilities: Array = []) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id_value in catalog:
		var definition = catalog[id_value]
		if definition.required_capabilities.any(func(capability): return not capabilities.has(capability)): continue
		if definition.max_stacks == 0 or stacks.get(id_value, 0) < definition.max_stacks: ids.append(id_value)
	ids.sort_custom(func(a, b): return String(a) < String(b))
	return ids

static func sample(catalog: Dictionary, stacks: Dictionary, rng: RandomNumberGenerator, capabilities: Array = []) -> Array[StringName]:
	var pool = eligible(catalog, stacks, capabilities)
	var offer: Array[StringName] = []
	for i in range(3):
		var index = rng.randi_range(0, pool.size() - 1)
		offer.append(pool[index])
		pool.remove_at(index)
	return offer

static func eligible_skills(active_skills: Dictionary, stacks: Dictionary, equipped_skills: Array, max_skill_slots: int = 4) -> Array[StringName]:
	var ids: Array[StringName] = []
	var can_add_new: bool = equipped_skills.size() < max_skill_slots
	for id_value in active_skills:
		var def = active_skills[id_value]
		var rank: int = int(stacks.get(id_value, 0))
		if rank >= def.max_rank: continue
		if not equipped_skills.has(id_value) and not can_add_new: continue
		ids.append(id_value)
	ids.sort_custom(func(a, b): return String(a) < String(b))
	return ids

static func sample_mixed(upgrades: Dictionary, active_skills: Dictionary, stacks: Dictionary, equipped_skills: Array, rng: RandomNumberGenerator, capabilities: Array = [], max_skill_slots: int = 4, guarantee_skill: bool = false) -> Array[StringName]:
	var upgrade_pool: Array[StringName] = eligible(upgrades, stacks, capabilities)
	var skill_pool: Array[StringName] = eligible_skills(active_skills, stacks, equipped_skills, max_skill_slots)
	var offer: Array[StringName] = []
	if guarantee_skill and not skill_pool.is_empty():
		var idx: int = rng.randi_range(0, skill_pool.size() - 1)
		offer.append(skill_pool[idx])
		skill_pool.remove_at(idx)
	# Combine remaining pools; give active skills gentle extra representation until build matures,
	# while preventing duplicate IDs in the 3-card offer.
	var combined: Array[StringName] = []
	combined.append_array(upgrade_pool)
	combined.append_array(skill_pool)
	var bonus_skill_weight: bool = equipped_skills.size() < max_skill_slots
	while offer.size() < 3 and not combined.is_empty():
		var picked: StringName
		if bonus_skill_weight and not skill_pool.is_empty() and offer.size() < 2 and rng.randf() < 0.38:
			var s_idx: int = rng.randi_range(0, skill_pool.size() - 1)
			picked = skill_pool[s_idx]
			skill_pool.remove_at(s_idx)
			combined.erase(picked)
		else:
			var c_idx: int = rng.randi_range(0, combined.size() - 1)
			picked = combined[c_idx]
			combined.remove_at(c_idx)
			skill_pool.erase(picked)
		offer.append(picked)
	return offer
