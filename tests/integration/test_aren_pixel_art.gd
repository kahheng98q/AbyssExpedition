extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")
const Pixel = preload("res://scripts/combat/pixel_actor_presentation.gd")
const Baker = preload("res://tools/bake_aren_art.gd")

func palette(image: Image) -> Dictionary:
	var result = {}
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x, y)
			if c.a > 0: result[c.to_rgba32()] = true
	return result

func run(t) -> void:
	var source = Image.new()
	source.load_png_from_buffer(FileAccess.get_file_as_bytes(Baker.SOURCE))
	t.check(FileAccess.get_sha256(Baker.SOURCE) == Baker.SOURCE_SHA256, "Aren approved source byte identity")
	t.check(source.get_size() == Vector2i(307, 102), "approved source dimensions")
	var approved_palette = palette(source)
	t.check(approved_palette.size() == 22, "22 measured source colors")
	var character: CharacterDefinition = load("res://data/characters/aren.tres")
	var visual = character.visual_set
	t.check(character.id == &"aren" and character.portrait != null and visual.validate().is_empty(), "existing Aren identity and portrait wired")
	for branch in [&"swordsman", &"swordmaster", &"abyss_swordsman"]:
		var sheet = Pixel.sheet_for(visual, branch)
		var image = sheet.get_image()
		t.check(image.get_size() == Vector2i(2112, 384), "96px four direction 88-frame layout " + branch)
		var binary = true
		var allowed = true
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var c = image.get_pixel(x, y)
				if c.a not in [0.0, 1.0]: binary = false
				if c.a > 0 and not approved_palette.has(c.to_rgba32()): allowed = false
		t.check(binary and allowed, "binary alpha and original colors " + branch)
		for direction in range(4):
			for column in range(22):
				t.check(image.get_region(Rect2i(column * 96, direction * 96, 96, 96)).get_used_rect().has_area(), "occupied %s %d/%d" % [branch, direction, column])
			var gait = {}
			for column in range(4, 10): gait[image.get_region(Rect2i(column * 96, direction * 96, 96, 96)).get_data()] = true
			t.check(gait.size() >= 4, "multi-pose movement " + branch)
			if branch == &"swordmaster" and direction in [1, 2, 3]:
				var single_bounds = visual.sprite_sheet.get_image().get_region(Rect2i(0, direction * 96, 96, 96)).get_used_rect()
				var dual_bounds = image.get_region(Rect2i(0, direction * 96, 96, 96)).get_used_rect()
				t.check(dual_bounds.end.x > single_bounds.end.x if direction == 1 else dual_bounds.position.x < single_bounds.position.x, "second blade remains outside body in side/back view " + str(direction))
			if branch == &"swordsman":
				var crop: Rect2i = Baker.CROPS[direction]
				var actual = image.get_region(Rect2i(Baker.ORIGINS[direction] + Vector2i(0, direction * 96), crop.size))
				var same = true
				for y in range(crop.size.y):
					for x in range(crop.size.x):
						var expected_pixel = source.get_pixelv(crop.position + Vector2i(x, y))
						var actual_pixel = actual.get_pixel(x, y)
						# Godot normalizes hidden RGB at alpha=0 during PNG import.
						if expected_pixel.a != actual_pixel.a or (expected_pixel.a > 0 and expected_pixel != actual_pixel): same = false
				t.check(same, "idle0 preserves approved visible pixels and alpha direction " + str(direction))
		t.check(sheet == visual.sprite_sheet if branch == &"swordsman" else sheet != visual.sprite_sheet, "branch selects configured blade silhouette " + branch)
	var neris: CharacterDefinition = load("res://data/characters/neris.tres")
	t.check(Pixel.sheet_for(neris.visual_set, &"star_hunter") == neris.visual_set.sprite_sheet, "unconfigured character keeps existing atlas")
	for invalid_value in [null, character.portrait]:
		var invalid = visual.duplicate()
		invalid.profession_sprite_sheets = {&"swordmaster": invalid_value}
		t.check(not invalid.validate().is_empty(), "missing or wrong-size override rejected")
	var invalid = visual.duplicate()
	invalid.profession_sprite_sheets = {&"": visual.sprite_sheet}
	t.check(not invalid.validate().is_empty(), "empty profession key rejected")
	invalid = visual.duplicate()
	invalid.sprite_sheet = null
	t.check(not invalid.validate().is_empty(), "overrides cannot exist without base atlas")
	for branch in ["swordsman", "swordmaster", "abyss_swordsman"]:
		var f = Fixture.create(t, &"aren", 101)
		var hero = f.run.hero
		if branch != "swordsman":
			f.run.progression.level = 15
			t.check(PromotionService.apply(f.run, "aren", branch), "normal branch promotion " + branch)
		t.check(hero.visual() == visual and hero.passive.id == &"resolute", "promotion preserves art and passive " + branch)
		t.check(Pixel.sheet_for(hero.visual(), hero.profession.id) == Pixel.sheet_for(visual, StringName(branch)), "rendered profession follows authoritative state " + branch)
		var victim = f.run.spawn_enemy(&"saltbound_thrall", hero.position + Vector2(24, 0))
		victim.health = ActorHealth.new(1000)
		t.check(AttackExecutor.try_activate(hero, f.run, 0), "real committed sword attack " + branch)
		f.run.damage.resolve_tick_hits(f.run, 0)
		t.check(victim.health.current < 1000 and hero.attack_until == 12, "actual damage and unchanged attack duration " + branch)
		var before: Vector2 = hero.position
		PlayerController.simulate(hero, Vector2(1, 1))
		t.check(hero.position != before and is_equal_approx(hero.velocity.length(), hero.stats.speed), "existing movement " + branch)
		var token = f.run.pause.acquire("manual", "aren-art")
		var tick: int = f.run.clock.tick
		f.run.simulation.advance(f.run, Vector2.RIGHT)
		t.check(f.run.clock.tick == tick, "pause freezes animation clock " + branch)
		f.run.pause.release(token, "aren-art")
		Fixture.dispose(f)
		await t.process_frame
	var profile = ProfileData.fresh()
	profile.active = "lia"
	profile.companions = ["aren"]
	var party = Fixture.create_party(t, profile)
	var companion = party.run.party[1]
	t.check(companion.definition.id == &"aren" and companion.is_companion and companion.visual() == visual, "normal Aren companion retains new art")
	var victim = party.run.spawn_enemy(&"saltbound_thrall", companion.position + Vector2(24, 0))
	victim.health = ActorHealth.new(1000)
	var expected: float = companion.stats.damage * PassiveExecutor.activation_damage(companion) * 0.5
	t.check(AttackExecutor.try_activate(companion, party.run, 0), "companion attacks normally")
	party.run.damage.resolve_tick_hits(party.run, 0)
	t.check(is_equal_approx(1000 - victim.health.current, expected), "unchanged half companion damage")
	Fixture.dispose(party)
	await t.process_frame
	var location = "user://tests/aren-art-%d/" % Time.get_ticks_usec()
	var writer = SaveCoordinator.new(location)
	t.check(writer.open(), "disposable profile opens")
	var saved = writer.payload.duplicate(true)
	saved.active = "aren"
	saved.companions = ["neris"]
	saved.tickets = 17
	saved.seed = 303
	t.check(writer.mutate(saved, writer.revision(), writer.operation_id()), "normal Aren party persists")
	var exact = writer.payload.duplicate(true)
	writer.close()
	writer = SaveCoordinator.new(location)
	t.check(writer.open() and writer.payload == exact, "reopen preserves profile without art migration")
	writer.close()
