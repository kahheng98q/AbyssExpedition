extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")
const Observer = preload("res://tests/fixtures/pacing_observer.gd")

func run(t) -> void:
	var p = ProfileData.fresh()
	p.companions = ["lia", "milo"]
	var f = Fixture.create_party(t, p)
	var r = f.run
	r.progression.pending = 1
	r.choices.present(r)
	var observer = Observer.new()
	observer.run = r
	var before = observer.final_state()
	var members = ProgressionProjection.party_snapshots(r)
	var identity = ProgressionProjection.choice_identity(r, &"upgrade")
	t.check(members.size() == 3 and members[1].companion and members.all(func(m): return m.living), "007 snapshot captures living mixed party once")
	t.check(ProgressionProjection.current(identity, r), "007 mounted identity matches run/generation/offer/token/options")
	members[0].stats.damage = 999
	members[0].baseline.max_health = 1
	members[0].stacks[&"might"] = 900
	members[0].bonuses[&"damage"] = 1
	identity.options[0] = &"not-an-upgrade"
	t.check(observer.final_state() == before, "007 detached snapshots preserve offers/RNG/stats/HP/class/counters/pause and all simulation state")
	t.check(not ProgressionProjection.current(identity, r), "007 foreign option cannot use mounted identity")
	t.check(not ProgressionProjection.valid_options([&"might", &"might", &"vitality"], r.catalog.upgrades, 3), "007 duplicate option IDs rejected without repair/reroll")
	identity = ProgressionProjection.choice_identity(r, &"upgrade")
	identity.generation += 1
	t.check(not ProgressionProjection.current(identity, r), "007 stale generation rejected")
	r.party[1].health.dead = true
	t.check(not ProgressionProjection.member_snapshot(r, r.party[1]).living, "007 downed recipient excluded")
	var removed = r.party.pop_back()
	t.check(not ProgressionProjection.member_snapshot(r, removed).living, "007 removed recipient excluded")
	r.party.append(removed)
	Fixture.dispose(f)
	await t.process_frame
	await upgrade_matrix(t)
	await upgrade_edges(t)

func upgrade_edges(t) -> void:
	var projection = ProgressionProjection.new()
	if not projection.has_method("upgrade_view"): return
	var payload = ProfileData.fresh()
	payload.companions = ["lia", "milo"]
	var f = Fixture.create_party(t, payload)
	var r = f.run
	for id in f.catalog.upgrades:
		var definition = f.catalog.upgrades[id]
		r.progression.stacks = {id: definition.max_stacks if definition.max_stacks > 0 else 10000000}
		for actor in r.party: preload("res://tests/fixtures/frozen_upgrade_effects.gd").derive(actor, r.progression)
		var view = projection.call("upgrade_view", r, id)
		if definition.max_stacks > 0:
			t.check(view.rank == view.next_rank and view.primary_lines == PackedStringArray(["AT CAP / unchanged"]), "007 every maximum rank stays unchanged " + String(id))
		else:
			t.check(view.next_rank == view.rank + 1 and Array(view.primary_lines).all(func(line): return line.length() < 38), "007 bounded large-value comparison " + String(id))
	r.progression.stacks.clear()
	for actor in r.party:
		preload("res://tests/fixtures/frozen_upgrade_effects.gd").derive(actor, r.progression)
		actor.health.current = 1
	r.hero.health.dead = true
	r.hero.health.current = 0
	var excluded = projection.call("upgrade_view", r, &"battle_mend")
	t.check(not excluded.members[0].applicable and not excluded.recipients.has(0) and excluded.recipients.size() == 2 and excluded.primary_lines[0].contains("Downed"), "007 excluded leader directs to real living recipients")
	preload("res://tests/fixtures/frozen_upgrade_effects.gd").apply(r.catalog.upgrades[&"battle_mend"], r.hero, r.progression)
	t.check(excluded.members[0].hp_after == 0 and r.hero.health.current == 0, "007 recovery never promises revival")
	# Configured heal order / recipient scope use the same independent old commit.
	r.hero.health.dead = false
	r.hero.health.current = 7
	var configured = r.catalog.upgrades[&"vitality"].duplicate(true)
	var heal = EffectDefinition.new()
	heal.kind = &"heal"
	heal.stat_category = &"max_health"
	heal.amount = 0.1
	heal.target_scope = "hero"
	configured.effects.append(heal)
	r.catalog.upgrades[&"vitality"] = configured
	var predicted = projection.call("upgrade_view", r, &"vitality")
	preload("res://tests/fixtures/frozen_upgrade_effects.gd").apply(configured, r.hero, r.progression)
	for member in predicted.members:
		t.check(member.hp_after == r.actor_by_id(member.actor_id).health.current, "007 ordered configured recovery including hero-only effect matches commit")
	Fixture.dispose(f)
	await t.process_frame

func upgrade_matrix(t) -> void:
	var projection = ProgressionProjection.new()
	t.check(projection.has_method("upgrade_view"), "007 contextual upgrade projection exists")
	if not projection.has_method("upgrade_view"): return
	for hero in ["aren", "lia", "milo"]:
		for mixed in [false, true]:
			var payload = ProfileData.fresh()
			payload.active = hero
			payload.companions = ["lia", "milo"] if hero == "aren" else (["aren", "milo"] if hero == "lia" else ["aren", "lia"])
			if not mixed: payload.companions = []
			var f = Fixture.create_party(t, payload)
			var r = f.run
			var professions = [r.hero.definition.base_profession.id]
			professions.append_array(r.hero.definition.base_profession.promotion_ids)
			for profession in professions:
				CharacterFactory.apply_run_profession(r.hero, String(profession))
				for prior in [false, true]:
					for full in [false, true]:
						for id in f.catalog.upgrades:
							r.progression.stacks.clear()
							if prior:
								for old_id in f.catalog.upgrades: r.progression.stacks[old_id] = 1
							for member in r.party:
								member.contract_bonuses = {&"damage": 0.17, &"max_health": 0.13}
								preload("res://tests/fixtures/frozen_upgrade_effects.gd").derive(member, r.progression)
								member.health.current = member.health.maximum if full else member.health.maximum * 0.31
							var observer = Observer.new()
							observer.run = r
							var before = observer.final_state()
							var view = projection.call("upgrade_view", r, id)
							t.check(observer.final_state() == before and view.primary_lines.size() <= 3, "007 inspect immutable/three primary lines " + String(id))
							var definition = f.catalog.upgrades[id]
							var capped = definition.max_stacks > 0 and r.progression.stacks.get(id, 0) >= definition.max_stacks
							if capped:
								t.check(view.next_rank == view.rank and view.limit.contains("CAP"), "007 cap never promises another rank")
								continue
							preload("res://tests/fixtures/frozen_upgrade_effects.gd").apply(definition, r.hero, r.progression)
							for comparison in view.members:
								var actor = r.actor_by_id(comparison.actor_id)
								for category in EffectDefinition.STATS:
									t.check(comparison.after.get(category) == actor.stats.get(category), "007 contextual stat matches separately frozen commit " + String(id) + "/" + String(category))
								t.check(comparison.hp_after == actor.health.current, "007 sequential heal/clamp matches original commit " + String(id))
								if id == &"echo_strike":
									t.check(" ".join(comparison.conditions).contains("arc" if actor.profession.weapon.mode == &"arc" else "shot"), "007 Echo explains each actual weapon mode")
			Fixture.dispose(f)
			await t.process_frame
