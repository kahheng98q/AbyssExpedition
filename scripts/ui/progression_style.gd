class_name ProgressionStyle
extends RefCounted

const GOLD = Color("e9ce95")
const INK = Color("0b1420")
const TEXT = Color("dfebe7")
const MUTED = Color("8fa8b5")

const UPGRADE_ART_DIR := "res://assets/ui/upgrades/"
const SKILL_ART_DIR := "res://assets/ui/skills/"
const UPGRADE_ICON_ORDER: Array[StringName] = [
	&"might", &"quick_hands", &"reach", &"echo_strike", &"ironhide", &"vitality",
	&"swift_boots", &"magnet", &"force", &"ember_touch", &"frost_mark", &"battle_mend",
]
const SKILL_ICON_ORDER: Array[StringName] = [
	&"runeblade_orbit", &"storm_chain", &"glacial_ring", &"astral_meteors", &"tide_glaive", &"cinder_pyre",
]
static var _upgrade_textures: Dictionary = {}

static func _upgrade_tex(filename: String) -> Texture2D:
	if not _upgrade_textures.has(filename):
		var path := UPGRADE_ART_DIR + filename
		_upgrade_textures[filename] = load(path) if ResourceLoader.exists(path) else null
	return _upgrade_textures[filename]

static func _skill_tex(filename: String) -> Texture2D:
	var key := "skill:" + filename
	if not _upgrade_textures.has(key):
		var path := SKILL_ART_DIR + filename
		_upgrade_textures[key] = load(path) if ResourceLoader.exists(path) else null
	return _upgrade_textures[key]

static func icon_index(id: StringName) -> int:
	return UPGRADE_ICON_ORDER.find(id)

static func skill_icon_index(id: StringName) -> int:
	return SKILL_ICON_ORDER.find(id)

static func medallion_texture(focused: bool) -> Texture2D:
	return _upgrade_tex("medallion_focus.png" if focused else "medallion_normal.png")

static func medallion_ring_texture() -> Texture2D:
	return _upgrade_tex("medallion_ring.png")

static func keycap_texture() -> Texture2D:
	return _upgrade_tex("keycap_badge.png")

static func draw_icon_40(canvas: CanvasItem, id: StringName, top_left: Vector2, fallback_color: Color) -> void:
	var idx := icon_index(id)
	if idx >= 0:
		var atlas := _upgrade_tex("upgrade_icons_40.png")
		if atlas != null:
			var pos := top_left.round()
			canvas.draw_texture_rect_region(atlas, Rect2(pos, Vector2(40, 40)), Rect2(idx * 40, 0, 40, 40))
			return
	var s_idx := skill_icon_index(id)
	if s_idx >= 0:
		var s_atlas := _skill_tex("skill_icons_40.png")
		if s_atlas != null:
			var pos := top_left.round()
			canvas.draw_texture_rect_region(s_atlas, Rect2(pos, Vector2(40, 40)), Rect2(s_idx * 40, 0, 40, 40))
			return
	icon(canvas, id, top_left + Vector2(20, 20), fallback_color, 2.0)

static func draw_icon_16(canvas: CanvasItem, id: StringName, top_left: Vector2, fallback_color: Color) -> void:
	var idx := icon_index(id)
	if idx >= 0:
		var atlas := _upgrade_tex("upgrade_icons_16.png")
		if atlas != null:
			var pos := top_left.round()
			canvas.draw_texture_rect_region(atlas, Rect2(pos, Vector2(16, 16)), Rect2(idx * 16, 0, 16, 16))
			return
	var s_idx := skill_icon_index(id)
	if s_idx >= 0:
		var s_atlas := _skill_tex("skill_icons_16.png")
		if s_atlas != null:
			var pos := top_left.round()
			canvas.draw_texture_rect_region(s_atlas, Rect2(pos, Vector2(16, 16)), Rect2(s_idx * 16, 0, 16, 16))
			return
	icon(canvas, id, top_left + Vector2(8, 8), fallback_color, 0.75)

static func draw_dash_icon_16(canvas: CanvasItem, dash_idx: int, top_left: Vector2, fallback_color: Color) -> void:
	var atlas := _skill_tex("dash_icons_16.png")
	if atlas != null and dash_idx >= 0 and dash_idx < 3:
		var pos := top_left.round()
		canvas.draw_texture_rect_region(atlas, Rect2(pos, Vector2(16, 16)), Rect2(dash_idx * 16, 0, 16, 16))
		return
	canvas.draw_rect(Rect2(top_left.round() + Vector2(3, 3), Vector2(10, 10)), fallback_color)

class RevealClock extends Node:
	var target: Control
	var started: int
	var delay_usec: int
	func _init(control: Control, delay: float) -> void:
		target = control
		started = Time.get_ticks_usec()
		delay_usec = roundi(delay * 1000000)
		process_mode = Node.PROCESS_MODE_ALWAYS
		target.set_meta("reveal_start_usec", started)

	func _process(_delta: float) -> void:
		var now = Time.get_ticks_usec()
		var progress = clampf((now - started - delay_usec) / 180000.0, 0.0, 1.0)
		target.modulate.a = 0.15 + 0.85 * (1.0 - pow(1.0 - progress, 2))
		if progress >= 1.0 or not target.is_visible_in_tree():
			target.modulate.a = 1.0
			target.set_meta("reveal_end_usec", now)
			queue_free()

# Presentation categories, never random rarity or gameplay multipliers.
static func category(definition: Resource) -> String:
	if definition is ActiveSkillDefinition:
		return "SKILL"
	match definition.effects[0].kind:
		&"burn", &"frost": return "ESSENCE"
		&"echo": return "TECHNIQUE"
	return "FOUNDATION" if definition.fallback else "DISCIPLINE"

static func tint(id: StringName) -> Color:
	match id:
		&"ember_touch", &"cinder_pyre": return Color("efb990")
		&"frost_mark", &"reach", &"magnet", &"glacial_ring", &"storm_chain": return Color("8fcce9")
		&"echo_strike", &"force": return Color("baa4e3")
		&"vitality", &"battle_mend", &"ironhide", &"tide_glaive": return Color("9edac1")
		&"runeblade_orbit": return Color("d8e5ee")
		&"astral_meteors": return Color("f0d48a")
	return GOLD

static func effect_lines(definition: Resource, melee: bool) -> PackedStringArray:
	var lines: PackedStringArray = []
	if definition is ActiveSkillDefinition:
		lines.append("%s %d" % [definition.count_label, definition.count_for(1)])
		lines.append("DMG %s%%" % number(definition.damage_scale_for(1) * 100.0))
		return lines
	for effect in definition.effects:
		var percent = number(effect.amount * 100) + "%"
		match effect.kind:
			&"percent":
				var names = {&"damage": "base damage", &"frequency": "attack rate", &"reach": "base reach", &"speed": "base speed", &"max_health": "base max HP", &"pickup_radius": "pickup range", &"knockback": "base knockback"}
				lines.append("+%s %s" % [percent, names.get(effect.stat_category, String(effect.stat_category).replace("_", " "))])
			&"flat": lines.append("+%s %s" % [number(effect.amount), String(effect.stat_category).replace("_", " ")])
			&"heal": lines.append("Restore %s max HP" % percent)
			&"heal_added": lines.append("Heal the added HP")
			&"echo": lines.append("+%s follow-up arc" % number(effect.amount) if melee else "+%s extra shot" % number(effect.amount)); lines.append("%s%% damage" % number(effect.secondary_scale * 100) if melee else "Same attack direction")
			&"burn": lines.append("Burn: %s damage" % percent); lines.append("Over %ss · refreshes" % number(effect.duration_ticks / 60.0))
			&"frost": lines.append("Slow: %s for %ss" % [percent, number(effect.duration_ticks / 60.0)]); lines.append("Susceptible foes only")
	return lines

static func number(value: float) -> String:
	return str(snappedf(value, 0.01)).trim_suffix(".0")

static func icon(canvas: CanvasItem, id: StringName, at: Vector2, color: Color, scale_value: float = 1.0) -> void:
	canvas.draw_set_transform(at.round(), 0, Vector2.ONE * scale_value)
	match id:
		&"might":
			canvas.draw_line(Vector2(-6, 7), Vector2(7, -6), color, 3)
			canvas.draw_line(Vector2(-6, 1), Vector2(0, 7), color, 2)
			canvas.draw_line(Vector2(-8, 9), Vector2(-4, 5), color, 3)
		&"echo_strike":
			for x in [-4, 4]: canvas.draw_polyline(PackedVector2Array([Vector2(x-3,-7), Vector2(x+3,0), Vector2(x-3,7)]), color, 2)
		&"ember_touch":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-7,3),Vector2(-3,-3),Vector2(0,-9),Vector2(3,-2),Vector2(7,3),Vector2(4,8),Vector2(-4,8)]), color)
			canvas.draw_line(Vector2(0,1),Vector2(0,6),INK,2)
		&"frost_mark":
			for i in 3:
				var ray = Vector2.from_angle(i * PI / 3) * 9
				canvas.draw_line(-ray, ray, color, 2)
		&"vitality", &"battle_mend":
			canvas.draw_rect(Rect2(-2,-8,4,16),color)
			canvas.draw_rect(Rect2(-8,-2,16,4),color)
			if id == &"battle_mend": canvas.draw_arc(Vector2.ZERO,11,0.2,4.8,12,color,1)
		&"ironhide":
			canvas.draw_polyline(PackedVector2Array([Vector2(-7,-7),Vector2(7,-7),Vector2(6,3),Vector2(0,9),Vector2(-6,3),Vector2(-7,-7)]),color,2)
			canvas.draw_line(Vector2(0,-5),Vector2(0,5),color,2)
		&"quick_hands":
			canvas.draw_arc(Vector2.ZERO,8,0,TAU,16,color,2)
			canvas.draw_polyline(PackedVector2Array([Vector2(0,-6),Vector2(0,0),Vector2(5,2)]),color,2)
		&"swift_boots":
			canvas.draw_polyline(PackedVector2Array([Vector2(-3,-8),Vector2(3,-8),Vector2(2,1),Vector2(8,5),Vector2(8,8),Vector2(-5,8),Vector2(-3,-8)]),color,2)
		&"reach":
			canvas.draw_line(Vector2(-9,0),Vector2(9,0),color,2)
			for side in [-1,1]: canvas.draw_polyline(PackedVector2Array([Vector2(side*5,-4),Vector2(side*9,0),Vector2(side*5,4)]),color,2)
		&"magnet":
			canvas.draw_arc(Vector2(0,-3),7,0,PI,12,color,3)
			for x in [-7,7]: canvas.draw_line(Vector2(x,-7),Vector2(x,-1),color,3)
		&"force":
			for x in [-7,-1,5]: canvas.draw_polyline(PackedVector2Array([Vector2(x,-6),Vector2(x+5,0),Vector2(x,6)]),color,2)
	canvas.draw_set_transform(Vector2.ZERO)

static func appear(control: Control, delay: float = 0.0) -> void:
	control.modulate.a = 0.15
	# Reading-time reveal: frame delta can be capped/accelerated in validation or
	# at high rendering rates. Bind a monotonic clock to the control's lifetime.
	control.add_child(RevealClock.new(control, delay))

static func branch_role(profession: ProfessionDefinition) -> String:
	match profession.attack_policy:
		&"swordmaster": return "DUAL BLADES / crowd sweep"
		&"abyss_swordsman": return "SPECTRAL BLADE / sustain"
		&"sharpshooter": return "PIERCING / line damage"
		&"star_hunter": return "RICOCHET / spread damage"
		&"elemental_sage": return "FIRE + FROST / control"
		&"void_caster": return "VOID RINGS / area control"
	return ""
