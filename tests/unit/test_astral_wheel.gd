extends RefCounted

func run(t) -> void:
	var content := ContentCatalog.new()
	t.root.add_child(content)
	t.check(content.load_all(), "content catalog loads AstralWheelDefinition")
	var def: AstralWheelDefinition = content.astral_wheel
	t.check(def != null and def.validate() == "", "AstralWheelDefinition is valid")
	t.check(def.number_buffs.size() == 7, "all 7 number buffs defined")
	t.check(def.hero_entries.size() == 7, "all 7 hero entries defined")
	# Invalid definition checks.
	var bad: AstralWheelDefinition = def.duplicate(true)
	bad.charge_cost = 0.0
	t.check(bad.validate() != "", "rejects zero charge cost")
	bad = def.duplicate(true)
	bad.number_buffs = bad.number_buffs.slice(0, 5)
	t.check(bad.validate() != "", "rejects incomplete digit table")
	bad = def.duplicate(true)
	bad.high_threshold = 80.0
	bad.surging_threshold = 50.0
	t.check(bad.validate() != "", "rejects inverted momentum thresholds")
	# Deterministic RNG stream check & isolation from global randf().
	var s1 := SeedStreams.new(777)
	var s2 := SeedStreams.new(777)
	t.check(SeedStreams.LABELS.has("astral_wheel"), "SeedStreams includes astral_wheel")
	var w1 := AstralWheelService.new(def, [&"aren", &"lia", &"milo", &"neris"], s1.stream("astral_wheel"))
	var w2 := AstralWheelService.new(def, [&"aren", &"lia", &"milo", &"neris"], s2.stream("astral_wheel"))
	for _i in range(50): randf()
	t.check(s1.stream("astral_wheel").state == s2.stream("astral_wheel").state, "astral_wheel RNG isolated from global randf()")
	# Momentum & resonance tier progression.
	t.check(w1.resonance_tier == "calm", "starts in calm tier")
	for k in range(8): w1.on_kill(k * 10)
	t.check(w1.resonance_tier == "high", "8 kills raises resonance to high")
	for k in range(10): w1.on_kill(100 + k * 10)
	t.check(w1.resonance_tier == "surging", "continued kills raise resonance to surging")
	t.check(w1.charge >= def.charge_cost, "kills fill spin charge")
	# Roster-independent deterministic spins.
	var r1 := []
	var r2 := []
	for step in range(5):
		w1._begin_spin(null, step * 200)
		w2._begin_spin(null, step * 200)
		r1.append([w1.target_portraits.duplicate(), w1.target_numbers.duplicate(), w1.planned_modulating, w1.planned_limit])
		r2.append([w2.target_portraits.duplicate(), w2.target_numbers.duplicate(), w2.planned_modulating, w2.planned_limit])
	t.check(r1 == r2, "same seed produces identical Astral Wheel spin sequence")
	# Check owned roster membership on portraits.
	var w_small := AstralWheelService.new(def, [&"aren", &"lia", &"milo"], SeedStreams.new(42).stream("astral_wheel"))
	var only_owned := true
	for step in range(25):
		w_small._begin_spin(null, step * 100)
		for p in w_small.target_portraits:
			if not w_small.owned_heroes.has(p): only_owned = false
	t.check(only_owned, "portrait reels only draw from owned Guild roster")
	# Check number buff modifiers and expiration.
	w1._apply_triple_number(null, 5, 100, 1.0)
	t.check(is_equal_approx(float(w1.stat_modifiers(100).damage_mult), 1.4), "555 Valiant Might grants +40% damage")
	t.check(w1.buff_remaining_ticks(100) == 840, "555 duration matches definition")
	t.check(is_equal_approx(float(w1.stat_modifiers(1000).damage_mult), 1.0), "expired buff returns to 1.0x")
	# Check 777 invincibility and Lucky Seven non-downgrade.
	w1._apply_triple_number(null, 7, 200, 1.0)
	t.check(bool(w1.stat_modifiers(250).invincible), "777 grants invincibility")
	w1._apply_lucky_seven(null, 300, 1.0)
	t.check(bool(w1.stat_modifiers(350).invincible), "Lucky Seven does not downgrade active 777 invincibility")
	content.free()
