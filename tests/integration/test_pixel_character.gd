extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")
const Pixel = preload("res://scripts/combat/pixel_actor_presentation.gd")
const Fault = preload("res://tests/fixtures/fault_file_store.gd")

func run(t) -> void:
	art(t)
	await profiles(t)
	await gameplay(t)

func art(t) -> void:
	var image = load("res://assets/actors/neris-atlas.png").get_image()
	t.check(image.get_size() == Vector2i(2112, 384), "88 native 96px cells preserve approved source detail")
	var colors = {}
	var alpha_valid = true
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color = image.get_pixel(x, y)
			if color.a not in [0.0, 1.0]: alpha_valid = false
			if color.a > 0: colors[color.to_rgba32()] = true
	var approved_image = load("res://assets/actors/neris-pixelsnapper-source.png").get_image()
	var approved_palette = {}
	for y in range(approved_image.get_height()):
		for x in range(approved_image.get_width()):
			var color = approved_image.get_pixel(x, y)
			if color.a > 0: approved_palette[color.to_rgba32()] = true
	t.check(alpha_valid and colors == approved_palette and colors.size() <= 24, "exact approved palette and binary alpha preserved")
	for direction in range(4):
		for column in range(22):
			var frame = image.get_region(Rect2i(column * 96, direction * 96, 96, 96))
			t.check(frame.get_used_rect().has_area(), "nonempty frame %d/%d" % [direction, column])
		var unique = {}
		for frame in range(6): unique[image.get_region(Rect2i((frame + 4) * 96, direction * 96, 96, 96)).get_data().hex_encode().sha256_text()] = true
		t.check(unique.size() >= 4, "readable multi-pose gait %d" % direction)
	var character: CharacterDefinition = load("res://data/characters/neris.tres")
	t.check(character.visual_set.sprite_cell_size == Vector2i(96, 96) and character.visual_set.validate() == "", "explicit native cell metadata validates")
	var invalid = character.visual_set.duplicate()
	invalid.sprite_cell_size = Vector2i(32, 32)
	t.check(invalid.validate() != "", "wrong atlas metadata rejected")
	invalid.sprite_cell_size = Vector2i(0, 48)
	t.check(invalid.validate() != "", "zero cell rejected")
	t.check(Pixel.sprite_rect(Vector2i(96, 96)).end.y == Pixel.sprite_rect(Vector2i(32, 32)).end.y, "reference reskin preserves previous foot anchor")
	t.check(Pixel.sprite_rect(Vector2i(96, 96)).size == Vector2(96, 96), "sprite is never rescaled to fit old cell")
	var approved = load("res://assets/actors/neris-pixelsnapper-source.png").get_image()
	var crops = [Rect2i(11, 4, 54, 85), Rect2i(85, 6, 43, 83), Rect2i(148, 5, 51, 84), Rect2i(215, 6, 50, 83)]
	var origins = [Vector2i(18, 10), Vector2i(28, 12), Vector2i(24, 11), Vector2i(22, 12)]
	for direction in range(4):
		var actual = image.get_region(Rect2i(origins[direction] + Vector2i(0, direction * 96), crops[direction].size))
		t.check(actual.get_data() == approved.get_region(crops[direction]).get_data(), "idle artwork exactly matches approved source, no repaint/rescale %d" % direction)
	t.check(FileAccess.get_sha256("res://assets/actors/neris-pixelsnapper-source.png") == "d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05", "approved PNG retained byte-for-byte")
	invalid.projectile_visual_offset = Vector2(NAN, 0)
	t.check(invalid.validate() != "", "nonfinite projectile height rejected")
	t.check(Pixel.state_for(true, true, true, true) == "death", "death outranks all states")
	t.check(Pixel.state_for(false, true, true, true) == "hurt", "hurt outranks attack")
	t.check(Pixel.state_for(false, false, true, true) == "attack", "attack outranks movement")
	for direction in range(4):
		t.check(Pixel.direction_for([Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT][direction]) == direction, "four cardinal facings")
	t.check(Pixel.direction_for(Vector2.ZERO, 2) == 2, "idle preserves facing")
	var dir8_vectors := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]
	for d8 in range(8):
		t.check(Pixel.direction_for_8(dir8_vectors[d8], 0, 0.0) == d8, "eight-direction facing " + str(d8))
	t.check(Pixel.direction_for_8(Vector2.ZERO, 5) == 5, "8-dir idle preserves diagonal facing")
	# Angular hysteresis keeps previous facing inside the +-6 deg boundary deadzone (22.5 + 4 = 26.5 deg from East).
	t.check(Pixel.direction_for_8(Vector2.from_angle(deg_to_rad(26.0)), 1, Pixel.HYSTERESIS_RAD) == 1, "8-dir hysteresis avoids boundary flicker")
	t.check(Pixel.direction_for_8(Vector2.from_angle(deg_to_rad(32.0)), 1, Pixel.HYSTERESIS_RAD) == 4, "8-dir switches cleanly past hysteresis band")
	t.check(Pixel.sheet_directions(character.visual_set.sprite_sheet, Vector2i(96, 96)) == 4, "detects 4-row hero atlas")
	var dummy8 := ImageTexture.create_from_image(Image.create(96 * 22, 96 * 8, false, Image.FORMAT_RGBA8))
	t.check(Pixel.sheet_directions(dummy8, Vector2i(96, 96)) == 8, "detects 8-row hero atlas")
	var valid8 := character.visual_set.duplicate()
	valid8.sprite_directions = 8
	valid8.sprite_sheet = dummy8
	t.check(valid8.validate() == "", "VisualSet validates 8-direction atlas")
	valid8.profession_sprite_sheets = {&"star_hunter": character.visual_set.sprite_sheet}
	t.check(valid8.validate() == "", "VisualSet allows 4-dir profession sheet alongside 8-dir base")
	t.check(Pixel.frame_for("attack", 0, 0) == 10 and Pixel.frame_for("attack", 11, 11) == 13, "shot animation spans real 12 ticks")
	t.check(Pixel.frame_for("hurt", 0, 7) == 15, "two hurt poses span real 8 ticks")
	t.check(Pixel.frame_for("death", 999, 999) == 21, "death holds last frame")
	for state in Pixel.OFFSETS:
		for tick in range(120):
			var frame = Pixel.frame_for(state, tick, tick)
			t.check(frame >= Pixel.OFFSETS[state] and frame < Pixel.OFFSETS[state] + Pixel.COUNTS[state], "animation never crosses cell range " + state)

func profiles(t) -> void:
	t.check(ProfileData.fresh().owned.has("neris"), "new profiles include free Neris")
	for fail_stage in ["", "rename", "readback"]:
		var location = "user://tests/neris-content-%d/" % Time.get_ticks_usec()
		DirAccess.make_dir_recursive_absolute(location)
		var original = ProfileData.fresh()
		original.owned.erase("neris")
		original.active = "lia"
		original.companions = ["milo"]
		original.seed = 303
		original.tickets = 17
		original.tokens = 8
		original.chapters.coast = true
		if fail_stage == "": original = RecruitmentService.candidate(original, 10, "old-pending-draw")
		var bytes = JSON.stringify(ProfileData.envelope(original, 1, "original"))
		var decoded: Dictionary = ProfileValidator.decode(bytes).payload
		var path = location.path_join("profile-1.json")
		var file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(bytes)
		file.close()
		var fault = Fault.new()
		fault.stage = fail_stage
		var writer = SaveCoordinator.new(location, fault)
		var opened = writer.open()
		if fail_stage != "":
			t.check(not opened and writer.state == "save-blocked" and not writer.payload.owned.has("neris"), "failed content grant retains previous profile " + fail_stage)
			var pending = writer.pending_bytes
			t.check(writer.retry() and writer.envelope.payload_json == JSON.parse_string(pending).payload_json, "Retry publishes the exact frozen entitlement")
		else: t.check(opened, "old schema4 profile loads and grants additive character")
		t.check(writer.payload.owned.has("neris") and writer.payload.receipt.result.kind == "starter-content", "old profile granted Neris through atomic writer")
		for field in ["active", "companions", "seed", "tickets", "tokens", "history", "draw_rng", "chapters"]:
			t.check(writer.payload[field] == decoded[field], "content grant preserves " + field)
		t.check(RecruitmentHistory.awaiting(writer.payload) == RecruitmentHistory.awaiting(decoded), "pending recruitment reveal preserved")
		t.check(writer.payload.receipt.result.previous_receipt == original.receipt and FileAccess.get_file_as_string(path) == bytes, "previous receipt and previous generation preserved")
		var saved = writer.payload.duplicate(true)
		var revision = writer.revision()
		writer.close()
		writer = SaveCoordinator.new(location)
		t.check(writer.open() and writer.payload == saved and writer.revision() == revision, "grant idempotent across exact reopen")
		writer.close()
		await t.process_frame

func gameplay(t) -> void:
	for branch in ["archer", "sharpshooter", "star_hunter"]:
		var f = Fixture.create(t, &"neris", 101)
		var run = f.run
		var hero = run.hero
		var base_speed: float = f.catalog.professions[&"archer"].starting_stats.speed
		t.check(is_equal_approx(hero.stats.speed, base_speed * 1.15), "Tide Stride applies +15% once " + branch)
		t.check(f.catalog.professions[&"archer"].starting_stats.speed == base_speed, "shared profession resource remains immutable")
		if branch != "archer":
			run.progression.level = 15
			t.check(PromotionService.apply(run, "neris", branch), "existing promotion applies " + branch)
			t.check(hero.visual().sprite_sheet != null and hero.passive.id == &"tide_stride", "promotion retains original character identity and passive")
		var enemy = run.spawn_enemy(&"saltbound_thrall", hero.position + Vector2(70, 0))
		enemy.stats.speed = 0
		enemy.health = ActorHealth.new(1000)
		t.check(AttackExecutor.try_activate(hero, run, 0) and run.projectiles.get_child_count() > 0, "real auto attack creates shot " + branch)
		var visual_shot = run.projectiles.get_child(0)
		t.check(visual_shot.position == hero.position and visual_shot.visual_offset() == Vector2(0, -30), "bow height is visual only; logical launch remains unchanged")
		visual_shot.visual_travelled = visual_shot.visual_target_distance
		t.check(visual_shot.visual_offset() == Vector2.ZERO, "visual arrow meets ground target at impact")
		visual_shot.visual_travelled = 0
		for tick in range(30):
			for shot in run.projectiles.get_children():
				if not shot.is_queued_for_deletion(): shot.simulate(tick)
			run.damage.resolve_tick_hits(run, tick)
		t.check(enemy.health.current < 1000, "projectile actually damages enemy " + branch)
		var before: Vector2 = hero.position
		PlayerController.simulate(hero, Vector2(1, 1))
		t.check(hero.position != before and is_equal_approx(hero.velocity.length(), hero.stats.speed), "normalized diagonal movement uses existing physics")
		var clock_before: int = run.clock.tick
		var token = run.pause.acquire("manual", "neris-test")
		run.simulation.advance(run, Vector2.RIGHT)
		t.check(run.clock.tick == clock_before, "pause freezes sprite and simulation clock")
		run.pause.release(token, "neris-test")
		Fixture.dispose(f)
		await t.process_frame
	var profile = ProfileData.fresh()
	profile.companions = ["neris"]
	var f = Fixture.create_party(t, profile)
	var companion = f.run.party[1]
	t.check(companion.definition.id == &"neris" and companion.is_companion and companion.visual().sprite_sheet != null, "Neris uses normal companion factory")
	var enemy = f.run.spawn_enemy(&"saltbound_thrall", companion.position + Vector2(50, 0))
	enemy.health = ActorHealth.new(1000)
	t.check(AttackExecutor.try_activate(companion, f.run, 0), "companion attacks")
	t.check(f.run.projectiles.get_child(0).damage == companion.stats.damage * 0.5, "companion retains half outgoing damage")
	Fixture.dispose(f)
	await t.process_frame
