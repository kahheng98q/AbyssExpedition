class_name RunStartSnapshot
extends RefCounted

var _seed: int
var _hero: StringName
var seed_value: int:
	get: return _seed
var hero_id: StringName:
	get: return _hero
var game_version: String = ProfileData.GAME
var _members: Array = []
var _owned_heroes: Array[StringName] = []
var _sera_owned: bool = false
var _astral_wheel_enabled: bool = true
var sera_owned: bool:
	get: return _sera_owned
var members: Array:
	get: return _members.duplicate(true)
var owned_heroes: Array[StringName]:
	get: return _owned_heroes.duplicate()
var astral_wheel_enabled: bool:
	get: return _astral_wheel_enabled
var engine_version: String = Engine.get_version_info().string

func _init(value: int = 0, hero: StringName = &"aren", party: Array = [], owns_sera: bool = false, owned: Array = [], enable_wheel: bool = true) -> void:
	assert(value >= 0 and value <= 2147483647)
	_seed = value
	_hero = hero
	_members = []
	for member in party:
		_members.append({"id": member.id, "level": 1, "profession": ProfileData.BASES[member.id], "passive": ProfileData.PASSIVES[member.id]})
	_sera_owned = owns_sera
	_astral_wheel_enabled = enable_wheel
	var hero_key := String(hero)
	var abyss_run: bool = ProfileData.is_abyss(hero_key)
	var pool: Array[String] = []
	if owned.is_empty():
		var defaults: Array = ProfileData.PLAYABLE_ENEMIES if abyss_run else (ProfileData.STARTERS + ["neris"])
		for starter in defaults:
			if not pool.has(starter): pool.append(starter)
	else:
		for id_value in owned:
			var key := String(id_value)
			if ProfileData.BASES.has(key) and ProfileData.is_abyss(key) == abyss_run and not pool.has(key):
				pool.append(key)
	if ProfileData.BASES.has(hero_key) and not pool.has(hero_key): pool.append(hero_key)
	pool.sort()
	_owned_heroes = []
	for key in pool: _owned_heroes.append(StringName(key))
	if not party.is_empty(): game_version = ProfileData.GAME
