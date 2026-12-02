class_name AstralWheelDefinition
extends Resource

@export var id: StringName = &"coast_astral_wheel"
@export var charge_cost: float = 100.0
@export var charge_per_kill: float = 10.0
@export var combat_trickle_per_tick: float = 0.10
@export var momentum_per_kill: float = 4.5
@export var momentum_per_hurt: float = 8.0
@export var momentum_decay_delay_ticks: int = 300
@export var momentum_decay_per_tick: float = 0.05
@export var high_threshold: float = 30.0
@export var surging_threshold: float = 70.0
@export var spin_ticks: int = 42
@export var lock_ticks: int = 24
@export var modulating_ticks: int = 66
@export var resolve_ticks: int = 60
@export var cooldown_ticks: int = 30
@export var abyssal_corruption_min: int = 50
@export var abyssal_corruption_high: int = 80
@export var abyssal_chance_min: float = 0.25
@export var abyssal_chance_high: float = 0.45
@export var abyssal_speed_scale: float = 0.75
@export var abyssal_power_multiplier: float = 1.35
@export var modulating_odds: Dictionary = {"calm": 0.16, "high": 0.24, "surging": 0.34}
@export var limit_conversion_odds: Dictionary = {"calm": 0.28, "high": 0.36, "surging": 0.45}
@export var triple_number_chance: float = 0.24
@export var lucky_seven_chance: float = 0.28
@export var number_buffs: Array[Dictionary] = []
@export var hero_entries: Array[Dictionary] = []
@export var abyss_entries: Array[Dictionary] = []

const REQUIRED_HERO_KEYS := ["hero_id", "limit_title", "limit_kind", "limit_scale", "limit_radius", "relic_id", "relic_name", "relic_summary", "relic_stat", "relic_amount", "accent_hex"]
const REQUIRED_NUMBER_KEYS := ["digit", "id", "title", "duration_ticks", "color_hex"]

func hero_entry(hero_id: StringName) -> Dictionary:
	for entry in hero_entries:
		if StringName(entry.get("hero_id", "")) == hero_id:
			return entry
	for entry in abyss_entries:
		if StringName(entry.get("hero_id", "")) == hero_id:
			return entry
	return {}

func number_buff(digit: int) -> Dictionary:
	for entry in number_buffs:
		if int(entry.get("digit", -1)) == digit:
			return entry
	return {}

func validate() -> String:
	for value in [charge_cost, charge_per_kill, abyssal_speed_scale, abyssal_power_multiplier]:
		if not is_finite(value) or value <= 0.0:
			return "positive finite tuning value required"
	for value in [combat_trickle_per_tick, momentum_per_kill, momentum_per_hurt, momentum_decay_per_tick, high_threshold, surging_threshold, abyssal_chance_min, abyssal_chance_high, triple_number_chance, lucky_seven_chance]:
		if not is_finite(value) or value < 0.0:
			return "non-negative finite tuning value required"
	if high_threshold >= surging_threshold or surging_threshold > 100.0:
		return "invalid momentum thresholds"
	for ticks in [spin_ticks, lock_ticks, modulating_ticks, resolve_ticks, cooldown_ticks, momentum_decay_delay_ticks]:
		if ticks <= 0:
			return "positive tick durations required"
	if abyssal_corruption_min < 0 or abyssal_corruption_min > abyssal_corruption_high or abyssal_corruption_high > 100:
		return "invalid abyssal corruption thresholds"
	if abyssal_chance_min > 1.0 or abyssal_chance_high > 1.0 or triple_number_chance + lucky_seven_chance > 1.0:
		return "probability exceeds 1.0"
	for tier in ["calm", "high", "surging"]:
		if not modulating_odds.has(tier) or not limit_conversion_odds.has(tier):
			return "missing resonance tier odds: " + tier
		var m := float(modulating_odds[tier])
		var l := float(limit_conversion_odds[tier])
		if not is_finite(m) or not is_finite(l) or m < 0.0 or m > 1.0 or l < 0.0 or l > 1.0:
			return "invalid resonance probability for " + tier
	var seen_digits := {}
	for entry in number_buffs:
		if not (entry is Dictionary): return "number_buffs entries must be Dictionaries"
		for key in REQUIRED_NUMBER_KEYS:
			if not entry.has(key): return "number_buff missing key: " + key
		var d := int(entry.digit)
		if d < 1 or d > 7 or seen_digits.has(d): return "invalid or duplicate digit: " + str(d)
		if int(entry.duration_ticks) <= 0: return "non-positive buff duration for digit " + str(d)
		seen_digits[d] = true
	if seen_digits.size() != 7: return "number_buffs must define all digits 1..7"
	var seen_heroes := {}
	for group in [hero_entries, abyss_entries]:
		for entry in group:
			if not (entry is Dictionary): return "hero_entries must be Dictionaries"
			for key in REQUIRED_HERO_KEYS:
				if not entry.has(key): return "hero_entry missing key: " + key
			var hid := String(entry.hero_id)
			if hid.is_empty() or seen_heroes.has(hid): return "invalid or duplicate hero_id: " + hid
			if not is_finite(float(entry.limit_scale)) or float(entry.limit_scale) <= 0.0: return "invalid limit_scale for " + hid
			if not is_finite(float(entry.limit_radius)) or float(entry.limit_radius) <= 0.0: return "invalid limit_radius for " + hid
			seen_heroes[hid] = true
	if hero_entries.is_empty(): return "hero_entries cannot be empty"
	return ""
