class_name RunProgression
extends RefCounted

const MAX_ACTIVE_SKILLS := 4

var level: int = 1
var xp: int = 0
var pending: int = 0
var stacks: Dictionary = {}
var pickups: Dictionary = {}
var branches: Dictionary = {}
var equipped_skills: Array[StringName] = []

func collect_xp(id_value: int, value: int) -> bool:
	if pickups.has(id_value) or value < 0: return false
	pickups[id_value] = true
	xp += value
	while xp >= 100 * level:
		xp -= 100 * level
		level += 1
		pending += 1
	return true

func has(id_value: StringName) -> bool:
	return stacks.get(id_value, 0) > 0

func skill_rank(id_value: StringName) -> int:
	return int(stacks.get(id_value, 0)) if equipped_skills.has(id_value) else 0

func has_skill(id_value: StringName) -> bool:
	return equipped_skills.has(id_value) and int(stacks.get(id_value, 0)) > 0

func can_equip_new_skill() -> bool:
	return equipped_skills.size() < MAX_ACTIVE_SKILLS

func grant_skill(id_value: StringName, max_rank: int = 5) -> int:
	if not equipped_skills.has(id_value):
		if equipped_skills.size() >= MAX_ACTIVE_SKILLS: return 0
		equipped_skills.append(id_value)
	var next_rank: int = mini(max_rank, int(stacks.get(id_value, 0)) + 1)
	stacks[id_value] = next_rank
	return next_rank
