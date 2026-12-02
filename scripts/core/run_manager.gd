extends Node2D

@warning_ignore("unused_signal") # Emitted by the run-owned ChoiceCoordinator.
signal choice_presented(offer_id: int, options: Array)
@warning_ignore("unused_signal")
signal promotion_presented(offer_id: int, hero_id: String)
signal choice_closed
@warning_ignore("unused_signal") # Accepted mutations only; presentation subscribers do not own rules.
signal progression_applied(kind: StringName, id: StringName, actor_id: int)
signal state_changed
signal run_finished(summary: Dictionary)
signal rescue_presented
signal event_presented
signal attack_committed(fact: Dictionary)
signal damage_accepted(fact: Dictionary)
signal branch_heal_applied(fact: Dictionary)
signal rush_started(tick: int, actor_id: int)
signal hostile_shot_fired(tick: int)
signal hit_confirmed(point: Vector2, direction: Vector2, amount: float, fatal: bool, friendly: bool)
@warning_ignore("unused_signal") # Pure presentation: emitted at the existing pickup moment.
signal xp_collected(from_position: Vector2, amount: int)

var combat_audio: CombatAudio
var last_hit_meta: Dictionary = {} # presentation-only, set around hit_confirmed
var catalog: ContentCatalog
var snapshot: RunStartSnapshot
var clock: RunClock = RunClock.new()
var pause: PauseCoordinator = PauseCoordinator.new()
var progression: RunProgression = RunProgression.new()
var choices: ChoiceCoordinator = ChoiceCoordinator.new()
var simulation: SimulationCoordinator = SimulationCoordinator.new()
var damage: DamageService = DamageService.new()
var spawns: SpawnDirector = SpawnDirector.new()
var rng: SeedStreams
var trace: ReplayTrace
var phase: String = "preparation"
var hero
var party: Array = []
var boss_actor
var enemies: Array = []
var registry: Dictionary = {}
var dead_actors: Array = []
var deaths: Array = []
var followups: Array[Dictionary] = []
var activation_heals: Dictionary = {}
var delayed_impacts: Array[Dictionary] = []
var boss_hits: Array[Dictionary] = []
var sequence: int = 0
var request_id: int = 0
var kills: int = 0
var summary: Dictionary = {}
var manual_token: int = -1
var generation: int = 0
var rescue: RescueObjective = RescueObjective.new()
var rescue_zone
var corruption: CorruptionService = CorruptionService.new()
var astral_wheel: AstralWheelService
var active_skills: ActiveSkillExecutor
var dash: DashExecutor = DashExecutor.new()
var telemetry: RunTelemetry = RunTelemetry.new()
var coins: int = 0
var events: EventDirector = EventDirector.new()
var rescue_results: Array[Dictionary] = []
@onready var actors = $CombatWorld/Actors
@onready var projectiles = $CombatWorld/Projectiles
@onready var pickups = $CombatWorld/Pickups
@onready var telegraphs = $CombatWorld/Telegraphs
@onready var effects = $CombatWorld/Effects
@onready var opening_warnings: CanvasLayer = $OpeningWarnings
@onready var camera: Camera2D = $Camera2D

func start(content: ContentCatalog, start_state: RunStartSnapshot, run_generation: int = 1) -> void:
	catalog = content
	snapshot = start_state
	rescue.owned_at_start = snapshot.sera_owned
	generation = run_generation
	damage.generation = generation
	rng = SeedStreams.new(snapshot.seed_value)
	astral_wheel = AstralWheelService.new(catalog.astral_wheel, snapshot.owned_heroes, rng.stream("astral_wheel"), snapshot.astral_wheel_enabled)
	active_skills = ActiveSkillExecutor.new(rng.stream("active_skills"))
	dash = DashExecutor.new()
	trace = ReplayTrace.new(snapshot, catalog.digest)
	corruption.changed.connect(func():
		$CombatWorld/CoastField.set_corruption(corruption.value)
		state_changed.emit())
	hero = CharacterFactory.create(catalog.characters[snapshot.hero_id], self)
	spawns.initialize_opening(hero.position)
	party = [hero]
	actors.add_child(hero)
	registry[0] = hero
	for index in range(1, snapshot.members.size()):
		var member = snapshot.members[index]
		var companion = CharacterFactory.create(catalog.characters[StringName(member.id)], self, index)
		actors.add_child(companion)
		party.append(companion)
		registry[companion.actor_id] = companion
	phase = "active"
	combat_audio = CombatAudio.new()
	combat_audio.name = "CombatAudio"
	add_child(combat_audio)
	combat_audio.bind_run(self)
	var feedback = preload("res://scripts/combat/combat_feedback.gd").new()
	feedback.name = "CombatFeedback"
	$CombatWorld.add_child(feedback)
	feedback.bind_run(self)
	var chime = preload("res://scripts/audio/progression_chime.gd").new()
	chime.name = "ProgressionChime"
	add_child(chime)
	chime.bind_run(self)
	var xp_chime = preload("res://scripts/audio/xp_pickup_chime.gd").new()
	xp_chime.name = "XpPickupChime"
	add_child(xp_chime)
	xp_chime.bind_run(self)
	var wheel_audio = preload("res://scripts/audio/astral_wheel_audio.gd").new()
	wheel_audio.name = "AstralWheelAudio"
	add_child(wheel_audio)
	wheel_audio.bind_run(self)
	var skill_vfx = preload("res://scripts/combat/combat_skill_vfx.gd").new()
	skill_vfx.name = "CombatSkillVFX"
	$CombatWorld.add_child(skill_vfx)
	skill_vfx.bind_run(self)
	var skill_audio = preload("res://scripts/audio/skill_audio.gd").new()
	skill_audio.name = "SkillAudio"
	add_child(skill_audio)
	skill_audio.bind_run(self)
	var alert_audio = preload("res://scripts/audio/ui_alert_audio.gd").new()
	alert_audio.name = "UIAlertAudio"
	add_child(alert_audio)
	alert_audio.bind_run(self)
	telemetry = RunTelemetry.new()
	telemetry.bind_run(self)
	$HUD/CombatHUD.bind_run(self)
	camera.position = hero.position
	state_changed.emit()

func _physics_process(_delta: float) -> void:
	if phase == "active":
		var dash_pressed: bool = (not pause.is_blocked()) and PlayerController.read_dash_action()
		simulation.advance(self, PlayerController.read_movement_actions(), dash_pressed)
		camera.position = hero.position.round()

func actor_by_id(identity: int):
	return registry.get(identity)

func queue_hit(target, value: float, direction: Vector2, force: float, burn: bool, frost: bool, tag: StringName = &"normal", source: StringName = &"") -> void:
	if phase != "active" or pause.is_blocked(): return
	# Hero contacts/hostile impacts resolve in the current tick. They cannot affect
	# an immune hero, so avoid allocating requests and permanent run dedup IDs.
	if target.is_hero and clock.tick < target.health.invulnerable_until: return
	if target.is_hero and astral_wheel != null and astral_wheel.stat_modifiers(clock.tick).invincible: return
	request_id += 1
	damage.enqueue_hit({"id": request_id, "generation": generation, "target": target.actor_id, "damage": value, "direction": direction, "knockback": force, "burn": burn, "frost": frost, "tag": tag, "source": source})

func mark_dead(actor) -> void:
	registry.erase(actor.actor_id)
	if actor.is_companion: return # downed for this run; no XP drop, kill, or removal
	if actor != hero:
		enemies.erase(actor)
		actor.dead_at = clock.tick
		dead_actors.append(actor)
		deaths.append(actor)

func drop_rewards() -> void:
	for actor in deaths:
		if actor.is_boss: continue
		kills += 1
		if astral_wheel != null: astral_wheel.on_kill(clock.tick)
		if active_skills != null: active_skills.on_enemy_killed(self, actor, clock.tick)
		var gem = catalog.scene("xp_gem").instantiate()
		gem.position = actor.position
		gem.value = roundi(actor.definition.xp_drop * corruption.modifiers().xp)
		gem.pickup_id = actor.actor_id
		pickups.add_child(gem)
	deaths.clear()

func spawn_enemy(id_value: StringName, point: Vector2, parent: int = -1, boss_role: bool = false, modifiers: Dictionary = {}):
	sequence += 1
	var actor = catalog.scene("boss" if boss_role else "enemy").instantiate()
	actor.setup(catalog.boss if boss_role else catalog.enemies[id_value], sequence, self, false, boss_role)
	if not boss_role:
		var spawn_modifiers = corruption.modifiers() if modifiers.is_empty() else modifiers
		actor.stats.damage *= spawn_modifiers.damage
		actor.corrupted = spawn_modifiers.damage > 1.0
	actor.position = point
	actor.parent_id = parent
	actor.deadline = clock.tick + (90 if boss_role else 0)
	actors.add_child(actor)
	enemies.append(actor)
	registry[actor.actor_id] = actor
	if boss_role: boss_actor = actor
	return actor

func create_warning(point: Vector2, shape: String, radius: float, direction: Vector2, angle: float, expires: int):
	var warning = catalog.scene("telegraph").instantiate()
	warning.position = point
	warning.geometry = shape
	warning.radius = radius
	warning.direction = direction
	warning.angle = angle
	warning.expires = expires
	telegraphs.add_child(warning)
	return warning

func create_arc(hit: Dictionary, tick: int) -> void:
	var arc = catalog.scene("melee_arc").instantiate()
	arc.run = self
	arc.position = hit.origin
	arc.direction = hit.direction
	arc.reach = hit.reach
	arc.angle = hit.angle
	arc.expires = tick + 10
	arc.visual_offset = hit.get("visual_offset", Vector2.ZERO)
	arc.is_companion = bool(hit.get("is_companion", false))
	if hit.has("sword_visual"):
		var visual = hit.sword_visual.duplicate(true)
		visual.born_tick = tick
		visual.expires_tick = tick + 10
		visual.make_read_only()
		arc.sword_visual = visual
	effects.add_child(arc)
	for actor in enemies:
		if arc.contains(hit.origin, hit.direction, hit.reach, hit.angle, actor.position):
			queue_hit(actor, hit.damage, hit.direction, hit.knockback, hit.burn, hit.frost, hit.get("tag", &"arc"), hit.get("source", &""))
			if hit.has("heal_source") and not damage.requests.is_empty():
				var request = damage.requests[-1]
				request["heal_source"] = hit.heal_source
				request["activation"] = hit.activation
				request["heal_fraction"] = hit.heal_fraction

func hostile_shot(point: Vector2, direction: Vector2, value: float, tick: int) -> void:
	var shot = catalog.scene("projectile").instantiate()
	shot.run = self
	shot.position = point
	shot.direction = direction
	shot.hostile = true
	shot.speed = 110.0
	shot.damage = value
	shot.knockback = 0
	shot.expires = tick + 180
	projectiles.add_child(shot)
	hostile_shot_fired.emit(tick)

func cleanup_effects(tick: int) -> void:
	for host in [telegraphs, effects]:
		for effect in host.get_children():
			if tick > effect.expires: effect.queue_free()
	for actor in dead_actors.duplicate():
		if tick >= actor.dead_at + 24:
			actor.queue_free()
			dead_actors.erase(actor)

func toggle_manual_pause() -> void:
	if phase != "active": return
	if manual_token < 0: manual_token = pause.acquire("manual", "menu")
	else:
		pause.release(manual_token, "menu")
		manual_token = -1

func finish(outcome: String) -> void:
	if phase != "active": return
	if outcome == "defeat" and rescue.state == "defending": rescue.advance(hero.position, false)
	phase = "results"
	$CombatWorld/CombatFeedback.clear_heals()
	if is_instance_valid(combat_audio): combat_audio.shutdown()
	choices.cancel(self)
	pause.cancel_all()
	spawns.terminate(self)
	damage.requests.clear()
	followups.clear()
	delayed_impacts.clear()
	summary = RunSummary.freeze(self, outcome)
	run_finished.emit(summary.duplicate(true))

func _exit_tree() -> void:
	if is_instance_valid(combat_audio): combat_audio.shutdown()
	spawns.terminate(self)
