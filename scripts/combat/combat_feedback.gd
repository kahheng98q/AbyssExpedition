extends Node2D

# Presentation only: bounded records, no gameplay RNG or simulation writes.
const LIMIT: int = 48
const LIFETIME: int = 36
const DEATH_LIMIT: int = 24
const DEATH_LIFETIME: int = 16
const XP_LIMIT: int = 24
const XP_LIFETIME: int = 9
const STEP_LIMIT: int = 24
const STEP_LIFETIME: int = 12
const ASTRAL_LIMIT: int = 8
const ASTRAL_LIFETIME: int = 54
const SPREAD = [-11.0, 9.0, -5.0, 12.0, 3.0, -9.0, 6.0]
var run
var bursts: Array[Dictionary] = []
var death_bursts: Array[Dictionary] = []
var xp_trails: Array[Dictionary] = []
var footsteps: Array[Dictionary] = []
var astral_callouts: Array[Dictionary] = []
var burst_serial: int = 0
var last_tick: int = -1
var font: Font = UITheme.body_bold_font()
var heal_records: Dictionary = {}
var last_heal_activation: Dictionary = {}
var progression_records: Dictionary = {} # one per current party actor, maximum three

func bind_run(expedition) -> void:
	unbind_run()
	run = expedition
	run.hit_confirmed.connect(on_hit)
	run.branch_heal_applied.connect(on_branch_heal)
	run.progression_applied.connect(on_progression)
	run.xp_collected.connect(on_xp_collected)
	if run.astral_wheel != null:
		run.astral_wheel.relic_collected.connect(on_astral_relic)
		run.astral_wheel.limit_triggered.connect(on_astral_limit)

func unbind_run() -> void:
	if is_instance_valid(run):
		if run.hit_confirmed.is_connected(on_hit): run.hit_confirmed.disconnect(on_hit)
		if run.branch_heal_applied.is_connected(on_branch_heal): run.branch_heal_applied.disconnect(on_branch_heal)
		if run.progression_applied.is_connected(on_progression): run.progression_applied.disconnect(on_progression)
		if run.xp_collected.is_connected(on_xp_collected): run.xp_collected.disconnect(on_xp_collected)
		if run.astral_wheel != null:
			if run.astral_wheel.relic_collected.is_connected(on_astral_relic): run.astral_wheel.relic_collected.disconnect(on_astral_relic)
			if run.astral_wheel.limit_triggered.is_connected(on_astral_limit): run.astral_wheel.limit_triggered.disconnect(on_astral_limit)
	clear_heals()
	progression_records.clear()
	death_bursts.clear()
	xp_trails.clear()
	footsteps.clear()
	astral_callouts.clear()
	run = null

func clear_heals() -> void:
	heal_records.clear()
	last_heal_activation.clear()
	queue_redraw()

static func format_heal(actual: float) -> String:
	return SwordPresentation.heal_text(actual)

func heal_position(source_id: int) -> Vector2:
	var source = run.actor_by_id(source_id) if is_instance_valid(run) else null
	return Vector2(source.position) if source != null and not source.health.dead else Vector2.INF

func on_branch_heal(fact: Dictionary) -> void:
	if not is_instance_valid(run) or run.phase != "active" or not fact.is_read_only(): return
	for key in ["generation", "tick", "source_id", "is_companion", "activation_id", "request_id", "actual_heal", "source_position"]:
		if not fact.has(key): return
	if fact.generation != run.generation or fact.tick != run.clock.tick: return
	if not (fact.actual_heal is float or fact.actual_heal is int) or not is_finite(fact.actual_heal) or fact.actual_heal <= 0: return
	var source = run.actor_by_id(fact.source_id)
	if source == null or source.health.dead or not run.party.has(source) or fact.is_companion != source.is_companion: return
	if fact.activation_id <= last_heal_activation.get(fact.source_id, 0): return
	last_heal_activation[fact.source_id] = fact.activation_id
	# Drop paused facts instead of keeping a queue to replay on resume.
	if run.pause.is_blocked(): return
	heal_records[fact.source_id] = {"generation": fact.generation, "source_id": fact.source_id, "activation_id": fact.activation_id, "actual_heal": float(fact.actual_heal), "born_tick": fact.tick, "expires_tick": fact.tick + LIFETIME}
	queue_redraw()

func on_hit(point: Vector2, direction: Vector2, amount: float, fatal: bool, friendly: bool) -> void:
	burst_serial += 1
	var meta: Dictionary = {}
	if is_instance_valid(run) and run.get("last_hit_meta") is Dictionary: meta = run.get("last_hit_meta")
	var tag: StringName = StringName(meta.get("tag", &"normal"))
	if bursts.size() >= LIMIT: bursts.pop_front()
	bursts.append({"point": point, "direction": direction, "amount": ceili(amount), "fatal": fatal, "friendly": friendly, "born": run.clock.tick, "tag": tag, "vx": SPREAD[burst_serial % SPREAD.size()], "serial": burst_serial})
	if fatal and not friendly:
		if death_bursts.size() >= DEATH_LIMIT: death_bursts.pop_front()
		death_bursts.append({"point": point, "direction": direction, "born": run.clock.tick, "corrupted": bool(meta.get("corrupted", false)), "is_boss": bool(meta.get("is_boss", false))})
	queue_redraw()

func on_xp_collected(from_position: Vector2, _amount: int) -> void:
	if not is_instance_valid(run) or run.phase != "active" or run.pause.is_blocked(): return
	if xp_trails.size() >= XP_LIMIT: xp_trails.pop_front()
	xp_trails.append({"from": from_position, "born": run.clock.tick})
	queue_redraw()

func on_progression(kind: StringName, id: StringName, actor_id: int) -> void:
	# Repeated choices overwrite instead of generating a particle backlog.
	for member in run.party:
		if member.health.dead or (kind == &"promotion" and member.actor_id != actor_id): continue
		progression_records[member.actor_id] = {"born": run.clock.tick, "major": kind == &"promotion", "tint": ProgressionStyle.GOLD if kind == &"promotion" else ProgressionStyle.tint(id)}
	queue_redraw()

func on_astral_relic(_hero_id: StringName, title: String, _summary: String, _kind: StringName, color: Color, world_pos: Vector2) -> void:
	if not is_instance_valid(run) or run.phase != "active" or run.pause.is_blocked(): return
	if astral_callouts.size() >= ASTRAL_LIMIT: astral_callouts.pop_front()
	astral_callouts.append({"point": world_pos, "text": "+ " + title.to_upper(), "color": color, "born": run.clock.tick, "ring": true})
	queue_redraw()

func on_astral_limit(_hero_id: StringName, title: String, color: Color, _abyssal: bool, _relic_name: String) -> void:
	if not is_instance_valid(run) or run.phase != "active" or run.pause.is_blocked() or run.hero == null: return
	if astral_callouts.size() >= ASTRAL_LIMIT: astral_callouts.pop_front()
	astral_callouts.append({"point": Vector2(run.hero.position), "text": title + "!", "color": color, "born": run.clock.tick, "ring": true})
	queue_redraw()

func expire(records: Array[Dictionary], lifetime: int) -> void:
	for i in range(records.size() - 1, -1, -1):
		if last_tick - records[i].born >= lifetime: records.remove_at(i)

func _process(_delta: float) -> void:
	if not is_instance_valid(run): return
	var removed = false
	for identity in progression_records.keys():
		if run.phase != "active" or not heal_position(identity).is_finite() or run.clock.tick - progression_records[identity].born >= 42:
			progression_records.erase(identity)
			removed = true
	for identity in heal_records.keys():
		if run.phase != "active" or not heal_position(identity).is_finite() or run.clock.tick >= heal_records[identity].expires_tick:
			heal_records.erase(identity)
			removed = true
	if run.phase != "active" and not (death_bursts.is_empty() and xp_trails.is_empty() and footsteps.is_empty() and astral_callouts.is_empty()):
		death_bursts.clear()
		xp_trails.clear()
		footsteps.clear()
		astral_callouts.clear()
		removed = true
	if removed: queue_redraw()
	if run.clock.tick == last_tick: return
	last_tick = run.clock.tick
	expire(bursts, LIFETIME)
	expire(death_bursts, DEATH_LIFETIME)
	expire(xp_trails, XP_LIFETIME)
	expire(footsteps, STEP_LIFETIME)
	expire(astral_callouts, ASTRAL_LIFETIME)
	if run.phase == "active":
		for member in run.party:
			if member.health.dead or member.velocity.length_squared() <= 1: continue
			if (last_tick + member.actor_id * 5) % 10 != 0: continue
			if footsteps.size() >= STEP_LIMIT: footsteps.pop_front()
			footsteps.append({"point": Vector2(member.position) + Vector2(0, 11), "born": last_tick, "dir": -member.velocity.normalized(), "companion": member.is_companion})
	queue_redraw()

func safe_direction(direction: Vector2) -> Vector2:
	return direction.normalized() if direction.length_squared() > 0.01 else Vector2.UP

func draw_footsteps() -> void:
	for step in footsteps:
		var age: int = run.clock.tick - step.born
		if age < 0 or age >= STEP_LIFETIME: continue
		var alpha: float = (1.0 - age / float(STEP_LIFETIME)) * (0.28 if step.companion else 0.45)
		var base: Vector2 = (step.point + step.dir * (age / 4.0)).round()
		draw_rect(Rect2(base, Vector2(2, 1)), Color("7b959e", alpha))
		draw_rect(Rect2(base + Vector2(-3, 1), Vector2(2, 1)), Color("7b959e", alpha * 0.8))

func draw_xp_trails() -> void:
	if run.hero == null: return
	var target: Vector2 = Vector2(run.hero.position)
	for trail in xp_trails:
		var age: int = run.clock.tick - trail.born
		if age < 0 or age >= XP_LIFETIME: continue
		var t: float = clampf(age / float(XP_LIFETIME), 0.0, 1.0)
		var pos: Vector2 = trail.from.lerp(target, t * t).round()
		var prev: Vector2 = trail.from.lerp(target, maxf(0.0, (t - 0.25) * (t - 0.25))).round()
		var tint := Color("6ce8f5", (1.0 - t * 0.6) * 0.85)
		draw_line(prev, pos, tint, 2)
		draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -2), pos + Vector2(2, 0), pos + Vector2(0, 2), pos + Vector2(-2, 0)]), Color("d6fbff", tint.a))
		if age >= XP_LIFETIME - 2:
			var glint: Vector2 = (target + Vector2(0, -4)).round()
			draw_line(glint - Vector2(3, 0), glint + Vector2(3, 0), Color("a8f4ff", 0.8), 1)
			draw_line(glint - Vector2(0, 3), glint + Vector2(0, 3), Color("a8f4ff", 0.8), 1)

func draw_death_bursts() -> void:
	for burst in death_bursts:
		var age: int = run.clock.tick - burst.born
		if age < 0 or age >= DEATH_LIFETIME: continue
		var t: float = age / float(DEATH_LIFETIME)
		var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
		var dir: Vector2 = safe_direction(burst.direction)
		var count: int = 8 if burst.is_boss else 6
		var tint := Color("c68af5") if burst.corrupted else Color("c4d8d4")
		tint.a = 1.0 - t
		for i in count:
			var ray: Vector2 = dir.rotated(lerpf(-1.3, 1.3, i / float(count - 1)))
			var dist: float = (4.0 + (i % 3) * 3.0) + eased * (14.0 + (i % 2) * 6.0)
			var at: Vector2 = (burst.point + ray * dist).round()
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), tint)
		if burst.is_boss: draw_arc(burst.point.round(), 6 + eased * 26, 0, TAU, 24, Color(tint, tint.a * 0.5), 1)

func _draw_pixel_spark(at: Vector2, sz: int, fill: Color, outline: Color) -> void:
	var p := at.round()
	draw_rect(Rect2(p.x - 1, p.y - 1, sz + 2, sz + 2), outline)
	draw_rect(Rect2(p.x, p.y, sz, sz), fill)

func _draw_pixel_diamond_hit(at: Vector2, r: int, fill: Color, outline: Color) -> void:
	var p := at.round()
	draw_rect(Rect2(p.x - r - 1, p.y - 1, (r + 1) * 2 + 1, 3), outline)
	draw_rect(Rect2(p.x - 1, p.y - r - 1, 3, (r + 1) * 2 + 1), outline)
	draw_rect(Rect2(p.x - r, p.y, r * 2 + 1, 1), fill)
	draw_rect(Rect2(p.x, p.y - r, 1, r * 2 + 1), fill)
	if r >= 2:
		draw_rect(Rect2(p.x - 1, p.y - 1, 3, 3), fill)

func draw_hit_sparks(burst: Dictionary, age: int, tint: Color) -> void:
	var torso_offset := Vector2(0, -24) if burst.friendly else Vector2(0, -18)
	var point: Vector2 = (burst.point + torso_offset).round()
	var dir: Vector2 = safe_direction(burst.direction)
	var tag: StringName = burst.tag
	var alpha: float = clampf((12.0 - age) / 10.0, 0.0, 1.0)
	var ink := Color("09131e", alpha * 0.92)
	var spark_tint := Color(tint, alpha)
	var count: int = 5 if (burst.fatal or tag == &"heavy") else 4
	var radius: float = 3.0 + age * (1.55 if (burst.fatal or tag == &"heavy") else 1.1)
	for i in count:
		var ray: Vector2 = dir.rotated(lerpf(-1.05, 1.05, i / float(count - 1)))
		var pos: Vector2 = (point + ray * radius).round()
		var tail: Vector2 = (pos + ray * maxf(1.0, 5.0 - age * 0.45)).round()
		draw_line(pos, tail, ink, 3.0)
		draw_line(pos, tail, spark_tint, 1.0)
		if age < 6:
			_draw_pixel_spark(pos, 2 if (age < 3 and i % 2 == 0) else 1, spark_tint, ink)
	if age < 4:
		var flash_r: int = (4 if (burst.fatal or tag == &"heavy") else 3) - (age / 2)
		_draw_pixel_diamond_hit(point, maxi(1, flash_r), Color("fff8e2", alpha), ink)
	if (tag == &"arc" or tag == &"heavy") and age < 5:
		# Crisp dark-outlined diagonal pixel slash-cut across the hit enemy's torso.
		var slash_axis: Vector2 = dir.rotated(0.75 if (int(burst.serial) % 2 == 0) else -0.75)
		var half_len: float = (10.0 if tag == &"heavy" else 7.0) + age * 1.0
		var cut_a := (point - slash_axis * half_len).round()
		var cut_b := (point + slash_axis * half_len).round()
		var cut_c := Color("f8e3a2", alpha) if (tag == &"heavy" or burst.fatal) else Color("fff8e4", alpha)
		draw_line(cut_a, cut_b, ink, 4.0)
		draw_line(cut_a, cut_b, cut_c, 2.0)
		if tag == &"heavy" and age < 4:
			var cross_axis: Vector2 = slash_axis.orthogonal()
			draw_line((point - cross_axis * (half_len * 0.72)).round(), (point + cross_axis * (half_len * 0.72)).round(), ink, 3.0)
			draw_line((point - cross_axis * (half_len * 0.72)).round(), (point + cross_axis * (half_len * 0.72)).round(), Color("dfc8fa", alpha), 1.0)
	match tag:
		&"pierce":
			if age < 5:
				draw_line((point - dir * 5.0).round(), (point + dir * (13.0 + age)).round(), ink, 4.0)
				draw_line((point - dir * 4.0).round(), (point + dir * (12.0 + age)).round(), Color("fff6dc", alpha), 2.0)
		&"burn":
			var ember_pos := (point + Vector2(0, -age * 0.7)).round()
			_draw_pixel_diamond_hit(ember_pos, 2 if age < 5 else 1, Color("f2b97e", alpha), ink)
			if age < 6:
				_draw_pixel_spark(ember_pos + Vector2(4, -3), 1, Color("fff0c4", alpha), ink)
		&"frost":
			var c := Color("8fd8f5", alpha)
			var hi := Color("ecfcff", alpha)
			var spread: float = 3.0 + age * 0.8
			for i in 4:
				var shard_dir := Vector2.from_angle(i * PI * 0.5 + PI * 0.25)
				_draw_pixel_spark(point + shard_dir * spread, 2 if age < 4 else 1, hi if age < 3 else c, ink)
		&"void":
			if age < 6:
				draw_arc(point, 4.0 + age * 1.1, 0, TAU, 14, ink, 3.0)
				draw_arc(point, 4.0 + age * 1.1, 0, TAU, 14, Color("c69cf2", alpha), 1.0)

func draw_damage_number(burst: Dictionary, age: int, tint: Color) -> void:
	if not UserSettings.flag("show_damage_numbers", true): return
	var size: int = 11
	var color := Color("bbf5e2")
	var prefix: String = ""
	var tag: StringName = burst.tag
	if burst.friendly:
		size = 14 if age < 4 else 13
		color = Color("ff9387")
		prefix = "-"
	elif burst.fatal or tag == &"heavy":
		size = 14 if age < 5 else 13
		color = Color("f8dfa0") if burst.fatal else Color("ffebb5")
	elif tag == &"burn":
		size = 9
		color = Color("efb990")
	elif tag == &"frost":
		size = 10
		color = Color("9fe0f5")
	elif tag == &"void":
		size = 10
		color = Color("cbb0f2")
	color.a = tint.a
	var t: float = clampf(age / 22.0, 0.0, 1.0)
	var rise: float = -18.0 - (22.0 * t - 9.0 * t * t)
	var text: String = prefix + str(burst.amount)
	var at: Vector2 = (burst.point + Vector2(burst.vx * t - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2, rise)).round()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0.02, 0.04, 0.06, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	if run == null: return
	draw_footsteps()
	draw_xp_trails()
	draw_death_bursts()
	for identity in progression_records:
		var point = heal_position(identity)
		if not point.is_finite(): continue
		var record = progression_records[identity]
		var age: int = run.clock.tick - record.born
		var color: Color = record.tint
		color.a = clampf((42-age)/18.0,0,1)
		var radius = 18 + minf(age,24)*0.65
		for i in (8 if record.major else 4):
			var ray = Vector2.from_angle(i*TAU/(8 if record.major else 4) - PI/2)
			draw_line((point+ray*radius).round(),(point+ray*(radius+5)).round(),color,2)
		if record.major: draw_arc(point, radius-3, 0, TAU, 24, Color(color,color.a*0.5),1)
	for burst in bursts:
		var age: int = run.clock.tick - burst.born
		if age < 0 or age >= LIFETIME: continue
		var tint = Color("ff9387") if burst.friendly else (Color("f8dfa0") if burst.fatal else Color("bbf5e2"))
		tint.a = clampf((LIFETIME - age) / 12.0, 0, 1)
		# Short directional impact; dispersed debris communicates a confirmed kill.
		if age < 12: draw_hit_sparks(burst, age, tint)
		draw_damage_number(burst, age, tint)
	if run.get_meta("sword_presentation_disabled", false): return
	for record in heal_records.values():
		var point = heal_position(record.source_id)
		if not point.is_finite(): continue
		var source = run.actor_by_id(record.source_id)
		SwordPresentation.draw_heal(self, font, point, record.actual_heal, run.clock.tick - record.born_tick, source.is_companion)
	for callout in astral_callouts:
		var age: int = run.clock.tick - int(callout.born)
		if age < 0 or age >= ASTRAL_LIFETIME: continue
		var alpha: float = clampf(float(ASTRAL_LIFETIME - age) / 18.0, 0.0, 1.0)
		var c: Color = callout.color
		if bool(callout.ring) and age < 22:
			var r: float = 10.0 + age * 1.4
			draw_arc(callout.point, r, 0.0, TAU, 18, Color(c.r, c.g, c.b, alpha * 0.65), 1.0)
		var label: String = String(callout.text)
		var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var at: Vector2 = (callout.point + Vector2(-w * 0.5, -24.0 - age * 0.35)).round()
		draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.02, 0.04, 0.06, alpha))
		draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(c.r, c.g, c.b, alpha))

func _exit_tree() -> void:
	unbind_run()
