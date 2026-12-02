extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var catalog = ContentCatalog.new()
	root.add_child(catalog)
	var valid = catalog.load_all()
	for path in preload("res://tests/script_manifest.gd").PATHS:
		var script = load(path)
		if script == null or not script.can_instantiate():
			catalog.errors.append("invalid script " + path)
			valid = false
	var invalid = StatBlock.new()
	if catalog.characters.size() != ContentCatalog.CHARACTERS.size() or ProfileData.fresh().owned.size() != ProfileData.STARTERS.size() + ProfileData.BONUS_STARTERS.size() or catalog.pool.hero_at(0) != "brann" or catalog.pool.hero_at(1) != "nyra":
		catalog.errors.append("M3/Abyss roster/initial ownership/pool interval mismatch")
		valid = false
	var bad_entry = GachaEntry.new()
	bad_entry.character_id = &"sera"
	if bad_entry.validate() == "":
		catalog.errors.append("story hero accepted into draw pool")
		valid = false
	invalid.max_health = NAN
	if invalid.validate().is_empty():
		catalog.errors.append("nonfinite fixture accepted")
		valid = false
	var effect = EffectDefinition.new()
	effect.kind = &"unregistered_capability"
	if effect.validate().is_empty():
		catalog.errors.append("unknown capability fixture accepted")
		valid = false
	for error in catalog.errors: printerr(error)
	print("CONTENT: %d root Resources; %d scenes; %d scripts; valid=%s; digest=%s" % [catalog.resources.size(), catalog.packed.size(), preload("res://tests/script_manifest.gd").PATHS.size(), valid, catalog.digest])
	catalog.free()
	quit(0 if valid else 1)
