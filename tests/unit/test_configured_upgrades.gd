extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")

func run(t) -> void:
	var f = Fixture.create(t)
	var changed = f.catalog.upgrades[&"battle_mend"].duplicate(true)
	for effect in changed.effects:
		if effect.kind == &"heal": effect.amount = 0.1
	f.catalog.upgrades[&"battle_mend"] = changed
	f.run.hero.health.current = 1
	UpgradeEffects.apply(changed, f.run.hero, f.run.progression)
	t.check(is_equal_approx(f.run.hero.health.current, 26), "Battle Mend healing reads its configured fraction")
	t.check(changed.has_method("effect_preview") and String(changed.call("effect_preview")).contains("10%"), "preview reads the same configured healing fraction")
	var burn_upgrade = f.catalog.upgrades[&"ember_touch"]
	var original = burn_upgrade.effects[0]
	var burn = original.duplicate(true)
	burn.amount = 0.6
	burn.duration_ticks = 120
	var status = StatusEffects.new()
	status.apply({"damage": 20.0, "burn": true}, 0, burn)
	t.check(status.burn_until == 120 and is_equal_approx(status.burn_damage, 6), "burn snapshots configured total and duration")
	Fixture.dispose(f)
	verify_pure_derivation(t)

func verify_pure_derivation(t) -> void:
	var effects = UpgradeEffects.new()
	t.check(effects.has_method("calculate"), "007 pure calculation seam exists before extraction")
	if not effects.has_method("calculate"): return
	var frozen = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/progression_derivation.json"))
	for row in frozen.cases:
		var f = Fixture.create(t, StringName(row.hero))
		var stacks = {}
		# JSON key sorting is not the original insertion order; reconstruct it.
		var ids = f.catalog.upgrades.keys()
		ids.sort()
		if row.reverse: ids.reverse()
		for id in ids: stacks[id] = int(row.stacks[String(id)])
		var bonuses = {&"damage": 0.17, &"max_health": 0.13}
		var baseline = f.run.hero.starting_stats
		var before = baseline.damage
		var result = effects.call("calculate", baseline, stacks, f.catalog.upgrades, row.companion, bonuses)
		f.run.progression.stacks = stacks.duplicate(true)
		f.run.hero.is_companion = row.companion
		f.run.hero.contract_bonuses = bonuses.duplicate(true)
		preload("res://tests/fixtures/frozen_upgrade_effects.gd").derive(f.run.hero, f.run.progression)
		for category in EffectDefinition.STATS:
			t.check(result.get(category) == f.run.hero.stats.get(category), "007 binary-exact archived derive parity %s/%s/%s/%s" % [row.hero, row.companion, row.reverse, category])
			t.check(absf(result.get(category) - float(row.stats[String(category)])) <= 0.000000000001, "007 serialized golden agrees beyond display precision " + String(category))
		result.damage = 999
		t.check(baseline.damage == before and stacks.size() == 12 and bonuses.damage == 0.17, "007 returned stats detached; inputs unchanged")
		Fixture.dispose(f)
	var baseline = StatBlock.new()
	baseline.damage = 9007199254740992.0
	var flat = EffectDefinition.new()
	flat.kind = &"flat"
	flat.stat_category = &"damage"
	flat.amount = 1
	var upgrade = UpgradeDefinition.new()
	upgrade.effects.assign([flat, flat.duplicate(true)])
	var result = effects.call("calculate", baseline, {&"ordered": 1}, {&"ordered": upgrade}, false, {})
	t.check(result.damage == baseline.damage, "007 retain per-effect rounding; do not aggregate two flats before adding")
	flat.target_scope = "hero"
	baseline.damage = 100
	upgrade.effects.assign([flat])
	result = effects.call("calculate", baseline, {&"ordered": 2}, {&"ordered": upgrade}, true, {&"damage": 0.25})
	t.check(result.damage == 125, "007 hero-only exclusion still retains companion contract baseline bonus")
