class_name BranchPreview
extends Control

# Independent, clipped 1x live attack preview for Archer and Mage promotion branches.
# Owns only local example visuals; never touches runs, saves, RNG, or audio.
const PixelPresentation = preload("res://scripts/combat/pixel_actor_presentation.gd")

var profession: ProfessionDefinition
var hero_def: CharacterDefinition
var branch_id: StringName
var accent: Color = UITheme.GOLD
var tick: int = 0
var cycle_ticks: int = 300 # 5-second loop at 60Hz (5 shots: 1..4 normal, 5th signature)
var shot_count: int = 0
var last_shot_tick: int = -100
var focused: bool = true
var host_occluded: bool = false
var stopped: bool = false
var _last_usec: int = -1
var _fraction: int = 0
var _window: Window

func setup(p: ProfessionDefinition, hero: CharacterDefinition) -> void:
	profession = p
	hero_def = hero
	branch_id = p.id
	accent = Color(p.visual_set.palette).lightened(0.15)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	custom_minimum_size = Vector2(246, 132)
	_window = get_window()
	if _window != null:
		focused = _window.has_focus()
		_window.focus_entered.connect(_on_focus_in)
		_window.focus_exited.connect(_on_focus_out)
	_last_usec = Time.get_ticks_usec()

func _on_focus_in() -> void:
	focused = true
	_last_usec = Time.get_ticks_usec()

func _on_focus_out() -> void:
	focused = false
	_last_usec = Time.get_ticks_usec()

func set_occluded(value: bool) -> void:
	host_occluded = value
	_last_usec = Time.get_ticks_usec()

func stop() -> void:
	stopped = true

func _exit_tree() -> void:
	if is_instance_valid(_window):
		if _window.focus_entered.is_connected(_on_focus_in): _window.focus_entered.disconnect(_on_focus_in)
		if _window.focus_exited.is_connected(_on_focus_out): _window.focus_exited.disconnect(_on_focus_out)

func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if stopped or not focused or host_occluded or not is_visible_in_tree():
		_last_usec = now
		return
	if _last_usec < 0:
		_last_usec = now
		return
	var elapsed: int = maxi(0, now - _last_usec)
	_last_usec = now
	_fraction += elapsed * 60
	while _fraction >= 1000000:
		_fraction -= 1000000
		tick += 1
		if tick >= cycle_ticks:
			tick = 0
			shot_count = 0
			last_shot_tick = -100
		if tick in [20, 75, 130, 185, 240]:
			shot_count += 1
			last_shot_tick = tick
	queue_redraw()

func _draw() -> void:
	if profession == null or hero_def == null: return
	# Framed dark-slate stage (strictly clipped to this control's bounds).
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a131c"))
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("2c424d"), false, 1)
	draw_rect(Rect2(2, 2, size.x - 4, 2), accent.darkened(0.2))
	# Ground baseline.
	var ground_y := size.y - 16.0
	draw_line(Vector2(10, ground_y), Vector2(size.x - 10, ground_y), Color("1e303c"), 1)
	# Draw hero at exact 1x native pixel scale on the left side, facing Right (row 1).
	var hero_anchor := Vector2(54, ground_y - 14)
	var visual: VisualSet = hero_def.visual_set
	if visual != null and visual.sprite_sheet != null:
		var cell: Vector2i = visual.sprite_cell_size
		var attacking := tick - last_shot_tick >= 0 and tick - last_shot_tick < 12
		var state := "attack" if attacking else "idle"
		var age := maxi(0, tick - last_shot_tick) if attacking else 0
		var col := PixelPresentation.frame_for(state, tick, age)
		var body_rect := PixelPresentation.sprite_rect(cell)
		# Clamp upward only if extremely tall staff would touch the top border (preserves 1:1 scale, never scales!).
		var draw_rect_local := Rect2(hero_anchor + body_rect.position, body_rect.size)
		var visible_top: float = draw_rect_local.position.y + float(visual.sprite_top_padding)
		if visible_top < 4.0:
			draw_rect_local.position.y += 4.0 - visible_top
		draw_rect(Rect2(hero_anchor + Vector2(-9, 10), Vector2(18, 3)), Color("09131e"))
		var right_row: int = PixelPresentation.right_row_for(visual)
		draw_texture_rect_region(PixelPresentation.sheet_for(visual, branch_id), draw_rect_local, Rect2(Vector2(col * cell.x, right_row * cell.y), Vector2(cell)), Color.WHITE)
		var adjusted_body := Rect2(draw_rect_local.position - hero_anchor, draw_rect_local.size)
		PixelPresentation.draw_branch_signature(self, branch_id, tick, adjusted_body, visual.sprite_top_padding, hero_anchor)
	# Draw target dummy markers & live branch attack animation on the right half.
	var shot_age: int = tick - last_shot_tick
	var is_fifth: bool = shot_count == 5
	var muzzle := Vector2(76, ground_y - 34)
	var targets: Array[Vector2] = [Vector2(146, ground_y - 32), Vector2(186, ground_y - 32), Vector2(222, ground_y - 32)]
	if branch_id == &"star_hunter":
		targets = [Vector2(154, ground_y - 38), Vector2(204, ground_y - 20)]
	elif branch_id in [&"elemental_sage", &"void_caster"]:
		targets = [Vector2(178, ground_y - 32)]
	for tpos in targets:
		_draw_target_dummy(tpos)
	if shot_age >= 0 and shot_age < 46:
		_draw_branch_effect(muzzle, targets, shot_age, is_fifth)
	# Crisp status caption at bottom-left / bottom-right.
	var font := UITheme.body_font()
	var counter := "SHOT %d / 5" % maxi(1, shot_count)
	var tag := _fifth_tag() if is_fifth else _normal_tag()
	draw_string(font, Vector2(8, size.y - 4), counter, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.MUTED)
	var tag_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(size.x - tag_w - 8, size.y - 4), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent if is_fifth else UITheme.LIGHT)

func _draw_target_dummy(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-6, -8), Vector2(12, 16)), Color("070d14"))
	draw_rect(Rect2(at + Vector2(-5, -7), Vector2(10, 14)), Color("263945"))
	draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 12)), Color("425e6d"), false, 1)

func _draw_branch_effect(muzzle: Vector2, targets: Array[Vector2], age: int, is_fifth: bool) -> void:
	var t := clampf(age / 20.0, 0.0, 1.0)
	match branch_id:
		&"sharpshooter":
			var end_x := lerpf(muzzle.x, size.x - 12.0, t)
			draw_line(muzzle, Vector2(end_x, muzzle.y), Color("7de88a"), 2)
			draw_rect(Rect2(end_x - 3, muzzle.y - 2, 5, 4), Color("e6ffda"))
			if is_fifth:
				for dy in [-18.0, 18.0]:
					var tip := muzzle.lerp(Vector2(size.x - 14.0, muzzle.y + dy), t)
					draw_line(muzzle, tip, Color("c2f7a8"), 1)
					draw_rect(Rect2(tip.x - 2, tip.y - 1, 4, 3), Color.WHITE)
		&"star_hunter":
			var p1 := targets[0]
			var p2 := targets[1]
			if age < 14:
				var pos := muzzle.lerp(p1, age / 14.0)
				draw_line(muzzle.lerp(p1, maxf(0.0, (age - 5) / 14.0)), pos, Color("72c6ff"), 2)
				PixelPresentation._draw_pixel_star(self, pos.round(), Color("bce8ff"), Color("070d14"))
			else:
				var rt := clampf((age - 14) / 14.0, 0.0, 1.0)
				var pos := p1.lerp(p2, rt)
				draw_line(p1, pos, Color("8fd4ff"), 2)
				PixelPresentation._draw_pixel_star(self, pos.round(), Color("f5e4a8"), Color("070d14"))
			if is_fifth and age >= 14:
				var pulse := clampf((age - 14) / 26.0, 0.0, 1.0)
				draw_arc(p1, 8 + pulse * 14, 0, TAU, 16, Color("8fd4ff", 1.0 - pulse * 0.7), 2)
				PixelPresentation._draw_pixel_star(self, p1.round(), Color("fff2ba"), Color("070d14"))
		&"elemental_sage":
			var target := targets[0]
			var is_fire := (shot_count % 2) == 1
			var col := Color("f5a65b") if is_fire else Color("82d4f5")
			if age < 14:
				var pos := muzzle.lerp(target, age / 14.0)
				PixelPresentation._draw_pixel_orb(self, pos.round(), col, Color.WHITE, Color("070d14"))
			else:
				var bt := clampf((age - 14) / 26.0, 0.0, 1.0)
				var rad := (26.0 if is_fifth else 16.0) * (0.35 + 0.65 * bt)
				draw_arc(target, rad, 0, TAU, 18, Color(col, 1.0 - bt * 0.75), 2)
				if is_fifth:
					draw_arc(target, rad * 0.68, 0, TAU, 16, Color("82d4f5", 1.0 - bt * 0.75), 2)
		&"void_caster":
			var target := targets[0]
			if age < 14:
				var pos := muzzle.lerp(target, age / 14.0)
				PixelPresentation._draw_pixel_diamond(self, pos.round(), 3, Color("c49ef5"), Color("070d14"))
			else:
				var vt := clampf((age - 14) / 28.0, 0.0, 1.0)
				var rad := 22.0 if is_fifth else 15.0
				draw_arc(target, rad, 0, TAU, 18, Color("a57ae0", 0.9 - vt * 0.6), 2)
				if is_fifth:
					var pull_r := lerpf(28.0, 6.0, vt)
					draw_arc(target, pull_r, 0, TAU, 16, Color("dfc8fa", 0.85 - vt * 0.5), 1)

func _normal_tag() -> String:
	match branch_id:
		&"sharpshooter": return "PIERCE ×3"
		&"star_hunter": return "RICOCHET"
		&"elemental_sage": return "FIRE / FROST"
		&"void_caster": return "VOID RING"
	return ""

func _fifth_tag() -> String:
	match branch_id:
		&"sharpshooter": return "5TH · 3-ARROW VOLLEY"
		&"star_hunter": return "5TH · STAR MARK"
		&"elemental_sage": return "5TH · TWIN BURST"
		&"void_caster": return "5TH · PULL VORTEX"
	return ""
