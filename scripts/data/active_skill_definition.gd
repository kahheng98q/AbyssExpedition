class_name ActiveSkillDefinition
extends Resource

const BEHAVIORS := [&"orbit", &"chain", &"nova", &"meteor", &"glaive", &"pyre"]

@export var id: StringName
@export var label: String = ""
@export var short_tag: String = "SKILL"
@export var description: String = ""
@export var accent_hex: String = "e9ce95"
@export var max_rank: int = 5
@export var behavior_kind: StringName = &"orbit"
@export var damage_scales: PackedFloat32Array = PackedFloat32Array()
@export var cooldown_ticks: PackedInt32Array = PackedInt32Array()
@export var counts: PackedInt32Array = PackedInt32Array()
@export var radii: PackedFloat32Array = PackedFloat32Array()
@export var duration_ticks: int = 120
@export var count_label: String = "Count"
@export var mastery_title: String = ""
@export var mastery_description: String = ""

func validate() -> String:
	if label.strip_edges().is_empty() or description.strip_edges().is_empty():
		return "active skill requires label and description"
	if behavior_kind not in BEHAVIORS:
		return "unknown active skill behavior: " + String(behavior_kind)
	if max_rank != 5:
		return "active skill max_rank must be 5"
	if damage_scales.size() != max_rank or cooldown_ticks.size() != max_rank or counts.size() != max_rank or radii.size() != max_rank:
		return "active skill per-rank arrays must match max_rank"
	for i in range(max_rank):
		if not is_finite(damage_scales[i]) or damage_scales[i] <= 0.0:
			return "invalid active skill damage_scale at rank %d" % (i + 1)
		if cooldown_ticks[i] <= 0:
			return "invalid active skill cooldown_ticks at rank %d" % (i + 1)
		if counts[i] <= 0:
			return "invalid active skill count at rank %d" % (i + 1)
		if not is_finite(radii[i]) or radii[i] <= 0.0:
			return "invalid active skill radius at rank %d" % (i + 1)
	if duration_ticks < 0:
		return "negative active skill duration"
	if mastery_title.strip_edges().is_empty() or mastery_description.strip_edges().is_empty():
		return "active skill requires mastery title and description"
	return ""

func rank_index(rank: int) -> int:
	return clampi(rank - 1, 0, max_rank - 1)

func damage_scale_for(rank: int) -> float:
	return damage_scales[rank_index(rank)]

func cooldown_for(rank: int) -> int:
	return cooldown_ticks[rank_index(rank)]

func count_for(rank: int) -> int:
	return counts[rank_index(rank)]

func radius_for(rank: int) -> float:
	return radii[rank_index(rank)]

func accent_color() -> Color:
	return Color(accent_hex)

func effect_preview() -> String:
	return description + " Mastery (R5): " + mastery_title + " — " + mastery_description
