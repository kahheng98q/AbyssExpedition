extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")

func run(t) -> void:
	var f = Fixture.create(t)
	var catalog: ContentCatalog = f.catalog
	# 1. Catalog separation & 12-upgrade golden contract preserved.
	t.check(catalog.upgrades.size() == 12, "classic upgrades catalog stays exactly 12 definitions")
	t.check(catalog.active_skills.size() == 6, "active_skills catalog loads all 6 definitions")
	t.check(catalog.all_level_offers().size() == 18, "combined level offer view contains 12 upgrades + 6 skills")
	for sid in ContentCatalog.ACTIVE_SKILLS:
		var id := StringName(sid)
		t.check(catalog.active_skills.has(id), "active skill loaded: " + sid)
		var def: ActiveSkillDefinition = catalog.active_skills[id]
		t.check(def.validate() == "", "active skill valid: " + sid)
		t.check(def.max_rank == 5 and def.damage_scales.size() == 5, "skill has 5 rank curves: " + sid)
	# Reject invalid ActiveSkillDefinition.
	var bad := ActiveSkillDefinition.new()
	bad.id = &"bad_skill"
	bad.label = "Bad"
	bad.description = "Bad"
	bad.behavior_kind = &"unknown_kind"
	t.check(bad.validate() != "", "ActiveSkillDefinition rejects unknown behavior_kind")

	# 2. All 9 professions have valid distinct dash configurations.
	var seen_policies: Dictionary = {}
	for pid in ContentCatalog.PROFESSIONS:
		var prof: ProfessionDefinition = catalog.professions[StringName(pid)]
		t.check(prof.validate() == "", "profession with dash config valid: " + pid)
		t.check(prof.dash_policy in ProfessionDefinition.DASH_POLICIES, "valid dash policy for " + pid)
		seen_policies[prof.dash_policy] = true
	t.check(seen_policies.size() == 9, "all 9 base and promoted professions have distinct dash policies")

	# 3. 4-slot cap & Rank 5 cap in RunProgression.
	var prog := RunProgression.new()
	for sid in [&"runeblade_orbit", &"storm_chain", &"glacial_ring", &"astral_meteors"]:
		t.check(prog.grant_skill(sid, 5) == 1, "equip skill " + String(sid))
	t.check(prog.equipped_skills.size() == 4 and not prog.can_equip_new_skill(), "4-slot cap enforced")
	t.check(prog.grant_skill(&"tide_glaive", 5) == 0 and not prog.has_skill(&"tide_glaive"), "5th unequipped skill blocked at 4-slot cap")
	for _i in range(10):
		prog.grant_skill(&"runeblade_orbit", 5)
	t.check(prog.skill_rank(&"runeblade_orbit") == 5, "skill rank clamps cleanly at Rank 5 Mastery")

	# 4. Mixed offer service: Lv2 guaranteed skill discovery, 4-slot filtering, determinism.
	var rng_a := SeedStreams.new(303).stream("upgrade_offers")
	var rng_b := SeedStreams.new(303).stream("upgrade_offers")
	var lv2_a := UpgradeOfferService.sample_mixed(catalog.upgrades, catalog.active_skills, {}, [], rng_a, [&"melee"], 4, true)
	var lv2_b := UpgradeOfferService.sample_mixed(catalog.upgrades, catalog.active_skills, {}, [], rng_b, [&"melee"], 4, true)
	t.check(lv2_a == lv2_b, "sample_mixed is strictly deterministic for identical seeds")
	t.check(lv2_a.size() == 3 and lv2_a[0] != lv2_a[1] and lv2_a[1] != lv2_a[2] and lv2_a[0] != lv2_a[2], "mixed offer always yields 3 distinct items")
	t.check(lv2_a.any(func(id): return catalog.active_skills.has(id)), "Lv2 guaranteed skill discovery includes at least 1 active skill")

	# When 4 slots are full, unequipped skills never appear in eligible_skills.
	var full_eligible := UpgradeOfferService.eligible_skills(catalog.active_skills, prog.stacks, prog.equipped_skills, 4)
	t.check(not full_eligible.has(&"tide_glaive") and not full_eligible.has(&"cinder_pyre"), "unequipped skills excluded once 4 slots are full")
	t.check(not full_eligible.has(&"runeblade_orbit"), "Rank 5 maxed skill excluded from further offers")
	t.check(full_eligible.has(&"storm_chain") and full_eligible.has(&"glacial_ring") and full_eligible.has(&"astral_meteors"), "equipped non-max skills remain eligible for rank-ups")

	# 5. Stat synergy & golden calculate isolation.
	var run = f.run
	UpgradeEffects.apply_level_choice(&"runeblade_orbit", run.hero, run.progression, catalog)
	t.check(run.progression.has_skill(&"runeblade_orbit") and run.progression.stacks[&"runeblade_orbit"] == 1, "apply_level_choice equips active skill cleanly")
	var base_syn: Dictionary = run.active_skills.synergy_stats(run, 0)
	UpgradeEffects.apply(catalog.upgrades[&"might"], run.hero, run.progression)
	UpgradeEffects.apply(catalog.upgrades[&"quick_hands"], run.hero, run.progression)
	UpgradeEffects.apply(catalog.upgrades[&"reach"], run.hero, run.progression)
	UpgradeEffects.apply(catalog.upgrades[&"ember_touch"], run.hero, run.progression)
	UpgradeEffects.apply(catalog.upgrades[&"frost_mark"], run.hero, run.progression)
	var boosted_syn: Dictionary = run.active_skills.synergy_stats(run, 0)
	t.check(boosted_syn.damage > base_syn.damage, "Might scales active skill damage")
	t.check(boosted_syn.haste > base_syn.haste, "Quick Hands scales active skill haste/cooldowns")
	t.check(boosted_syn.reach_mult > base_syn.reach_mult, "Reach scales active skill AoE/range")
	t.check(boosted_syn.burn and boosted_syn.frost, "Ember Touch & Frost Mark synergize with active skills")
	var base_cd: int = run.active_skills.effective_cooldown(180, base_syn.haste)
	var fast_cd: int = run.active_skills.effective_cooldown(180, boosted_syn.haste)
	t.check(fast_cd < base_cd, "haste reduces effective skill cooldown")

	# 6. ProgressionProjection formats active skill cards cleanly for Rank 0->1 and Rank 4->5 Mastery.
	var view_new := ProgressionProjection.upgrade_view(run, &"storm_chain")
	t.check(view_new.role == "NEW SKILL" and view_new.rank == 0 and view_new.next_rank == 1, "unowned skill projects as NEW SKILL 0 > 1")
	run.progression.stacks[&"storm_chain"] = 4
	run.progression.equipped_skills.append(&"storm_chain")
	var view_r5 := ProgressionProjection.upgrade_view(run, &"storm_chain")
	t.check(view_r5.role == "MASTERY R5" and String(view_r5.primary_lines[0]).contains("Thunderclap"), "Rank 4 -> 5 projects MASTERY R5 twist")

	# 7. Baked pixel icons exist with binary alpha and exact dimensions.
	for spec in [
		["res://assets/ui/skills/skill_icons_40.png", 240, 40],
		["res://assets/ui/skills/skill_icons_16.png", 96, 16],
		["res://assets/ui/skills/dash_icons_16.png", 48, 16],
	]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(spec[0]))
		t.check(img != null and img.get_width() == spec[1] and img.get_height() == spec[2], "baked icon atlas dimensions: " + spec[0])
		if img != null:
			var semi := 0
			for y in range(img.get_height()):
				for x in range(img.get_width()):
					var a := img.get_pixel(x, y).a
					if a > 0.01 and a < 0.99: semi += 1
			t.check(semi == 0, "baked icon atlas has strict binary alpha (0 semi-transparent pixels): " + spec[0])

	Fixture.dispose(f)
