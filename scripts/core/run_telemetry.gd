class_name RunTelemetry
extends RefCounted

const SOURCE_LABELS := {
	&"primary": "Primary Weapon",
	&"dash": "Combat Dash",
	&"astral_limit": "Astral Limit",
	&"passive": "Passive Skill",
	&"burn": "Ember Burn",
	&"runeblade_orbit": "Runeblade Orbit",
	&"storm_chain": "Storm Chain",
	&"glacial_ring": "Glacial Ring",
	&"astral_meteors": "Astral Meteors",
	&"tide_glaive": "Tide Glaive",
	&"cinder_pyre": "Cinder Pyre",
}

const SOURCE_COLORS := {
	&"primary": Color("a9e8d2"),
	&"dash": Color("f3dc9e"),
	&"astral_limit": Color("c6a6e8"),
	&"passive": Color("d8a6f0"),
	&"burn": Color("f0b36b"),
	&"runeblade_orbit": Color("f0d48a"),
	&"storm_chain": Color("8ad8ff"),
	&"glacial_ring": Color("9ad9f0"),
	&"astral_meteors": Color("f3dc9e"),
	&"tide_glaive": Color("75c4b8"),
	&"cinder_pyre": Color("e89b6b"),
}

var run
var damage_by_source: Dictionary = {}
var total_damage: float = 0.0
var damage_taken: float = 0.0
var peak_corruption: int = 0

func bind_run(owner) -> void:
	unbind_run()
	run = owner
	damage_by_source.clear()
	total_damage = 0.0
	damage_taken = 0.0
	peak_corruption = run.corruption.value if run != null and run.corruption != null else 0
	if run != null:
		run.hit_confirmed.connect(_on_hit_confirmed)
		run.state_changed.connect(_on_state_changed)

func unbind_run() -> void:
	if is_instance_valid(run):
		if run.hit_confirmed.is_connected(_on_hit_confirmed):
			run.hit_confirmed.disconnect(_on_hit_confirmed)
		if run.state_changed.is_connected(_on_state_changed):
			run.state_changed.disconnect(_on_state_changed)
	run = null

func _on_hit_confirmed(_point: Vector2, _direction: Vector2, amount: float, _fatal: bool, friendly: bool) -> void:
	if amount <= 0.0 or not is_finite(amount): return
	if friendly:
		damage_taken += amount
		return
	var meta: Dictionary = run.last_hit_meta if (is_instance_valid(run) and run.get("last_hit_meta") is Dictionary) else {}
	var source: StringName = StringName(meta.get("source", &""))
	if source == &"":
		source = &"primary"
	damage_by_source[source] = float(damage_by_source.get(source, 0.0)) + amount
	total_damage += amount

func _on_state_changed() -> void:
	if is_instance_valid(run) and run.corruption != null:
		peak_corruption = maxi(peak_corruption, run.corruption.value)

func snapshot() -> Dictionary:
	var sources: Dictionary = {}
	for key in damage_by_source:
		sources[String(key)] = float(damage_by_source[key])
	return {
		"total_damage": total_damage,
		"damage_taken": damage_taken,
		"peak_corruption": peak_corruption,
		"sources": sources,
	}

static func ranked_entries(telemetry_snapshot: Dictionary, catalog = null) -> Array[Dictionary]:
	var sources: Dictionary = telemetry_snapshot.get("sources", {})
	var total: float = maxf(0.0, float(telemetry_snapshot.get("total_damage", 0.0)))
	if total <= 0.0:
		for key in sources:
			total += float(sources[key])
	var list: Array[Dictionary] = []
	for raw_key in sources:
		var dmg: float = float(sources[raw_key])
		if dmg <= 0.0: continue
		var key := StringName(raw_key)
		var label_text: String = String(SOURCE_LABELS.get(key, String(key).replace("_", " ").capitalize()))
		if catalog != null and catalog.active_skills.has(key):
			label_text = catalog.active_skills[key].label
		var tint: Color = SOURCE_COLORS.get(key, Color("a9e8d2"))
		list.append({
			"id": String(key),
			"label": label_text,
			"damage": dmg,
			"share": dmg / maxf(1.0, total),
			"color": tint,
		})
	list.sort_custom(func(a, b):
		if is_equal_approx(a.damage, b.damage): return a.id < b.id
		return a.damage > b.damage)
	return list
