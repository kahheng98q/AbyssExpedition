class_name UpgradeEffects
extends RefCounted

static func apply(definition: UpgradeDefinition, actor, progression: RunProgression) -> void:
	progression.stacks[definition.id] = progression.stacks.get(definition.id, 0) + 1
	for member in actor.run.party:
		if not member.health.dead: apply_to(definition, member, progression)

static func apply_to(definition: UpgradeDefinition, actor, progression: RunProgression) -> void:
	var before = actor.health.maximum
	derive(actor, progression)
	for effect in definition.effects:
		if actor.is_companion and effect.target_scope == "hero": continue
		if effect.kind == &"heal_added": actor.health.heal((actor.health.maximum - before) * effect.amount)
		if effect.kind == &"heal": actor.health.heal(actor.health.maximum * effect.amount)

static func derive(actor, progression: RunProgression) -> void:
	actor.stats = calculate(actor.starting_stats, progression.stacks, actor.run.catalog.upgrades, actor.is_companion, actor.contract_bonuses)
	actor.health.maximum = actor.stats.max_health

static func calculate(baseline: StatBlock, stacks: Dictionary, catalog: Dictionary, companion: bool, contract_bonuses: Dictionary) -> StatBlock:
	var stats: StatBlock = baseline.duplicate(true)
	# Derive from immutable class baselines; percentages add within each category.
	# Preserve stack/effect insertion order, including interleaved flat effects.
	for id_value in stacks:
		var upgrade = catalog[id_value]
		var count = stacks[id_value]
		for effect in upgrade.effects:
			if companion and effect.target_scope == "hero": continue
			if effect.kind == &"percent":
				stats.set(effect.stat_category, stats.get(effect.stat_category) + baseline.get(effect.stat_category) * effect.amount * count)
			elif effect.kind == &"flat":
				stats.set(effect.stat_category, stats.get(effect.stat_category) + effect.amount * count)
	for category in contract_bonuses:
		stats.set(category, stats.get(category) + baseline.get(category) * contract_bonuses[category])
	return stats
