class_name CharacterDefinition
extends Resource

const ADJUSTMENT_KEYS := ["max_health_mult", "damage_mult", "speed_mult", "frequency_mult", "reach_mult"]

@export var id: StringName
@export var display_name: String
@export var base_profession: ProfessionDefinition
@export var portrait: Texture2D
@export var visual_set: VisualSet
@export var passive: SkillDefinition
@export var acquisition_route: String = "starter"
@export var faction: StringName = &"hero"
@export var stat_adjustments: Dictionary = {}
@export var description: String

func validate() -> String:
	if base_profession == null or visual_set == null: return "missing character dependencies"
	if acquisition_route not in ["starter", "story", "draw-exchange"] or passive == null: return "invalid acquisition route/passive"
	if faction not in [&"hero", &"abyss"]: return "invalid character faction"
	for key in stat_adjustments:
		if not (String(key) in ADJUSTMENT_KEYS): return "unknown stat adjustment: " + String(key)
		var value = stat_adjustments[key]
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) <= 0.0:
			return "invalid stat adjustment value: " + String(key)
	return ""
