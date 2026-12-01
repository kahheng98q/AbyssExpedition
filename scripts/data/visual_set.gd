class_name VisualSet
extends Resource

@export var id: StringName
@export var silhouette: String = "diamond"
@export var palette: Color = Color.WHITE
@export var idle: String = "procedural_idle"
@export var move: String = "procedural_move"
@export var attack: String = "procedural_attack"
@export var hurt: String = "procedural_hurt"
@export var death: String = "procedural_death"
@export var directional_flip: bool = true
@export var sprite_sheet: Texture2D
@export var corrupted_sprite_sheet: Texture2D
@export var profession_sprite_sheets: Dictionary = {}
@export var profession_portraits: Dictionary = {}
@export var sprite_cell_size: Vector2i = Vector2i(32, 32)
@export var sprite_directions: int = 4
@export var sprite_top_padding: int = 0
@export var projectile_visual_offset: Vector2 = Vector2.ZERO
@export var melee_visual_offset: Vector2 = Vector2.ZERO
@export var sword_identity: StringName = &""

func validate() -> String:
	if not is_finite(projectile_visual_offset.x) or not is_finite(projectile_visual_offset.y): return "nonfinite projectile visual offset"
	if not is_finite(melee_visual_offset.x) or not is_finite(melee_visual_offset.y): return "nonfinite melee visual offset"
	if not profession_sprite_sheets.is_empty() and sprite_sheet == null: return "profession sheets require a base atlas"
	if corrupted_sprite_sheet != null and sprite_sheet == null: return "corrupted sheet requires a base atlas"
	if sprite_directions not in [2, 4, 8]: return "sprite directions must be 2, 4, or 8"
	if sprite_sheet != null:
		if sprite_top_padding < 0 or sprite_top_padding >= sprite_cell_size.y: return "invalid sprite top padding"
		if sprite_cell_size.x <= 0 or sprite_cell_size.y <= 0: return "pixel actor cell size must be positive"
		if sprite_sheet.get_size() != Vector2(sprite_cell_size * Vector2i(22, sprite_directions)): return "pixel actor atlas must contain 22 by configured direction cells"
		if corrupted_sprite_sheet != null and corrupted_sprite_sheet.get_size() != sprite_sheet.get_size(): return "corrupted atlas must match base layout"
	for profession_id in profession_sprite_sheets:
		if not (profession_id is String or profession_id is StringName) or String(profession_id).is_empty(): return "invalid profession sheet key"
		var sheet = profession_sprite_sheets[profession_id]
		if not sheet is Texture2D: return "profession atlas must match base layout"
		var valid_sizes := [Vector2(sprite_cell_size * Vector2i(22, 4)), Vector2(sprite_cell_size * Vector2i(22, 8))]
		if sprite_directions == 2: valid_sizes.append(Vector2(sprite_cell_size * Vector2i(22, 2)))
		if not (sheet.get_size() in valid_sizes): return "profession atlas must match base layout"
	for profession_id in profession_portraits:
		if not (profession_id is String or profession_id is StringName) or String(profession_id).is_empty(): return "invalid profession portrait key"
		var portrait_tex = profession_portraits[profession_id]
		if not portrait_tex is Texture2D or portrait_tex.get_size().x <= 0 or portrait_tex.get_size().y <= 0: return "profession portrait must be a valid texture"
	if sword_identity not in [&"", &"single", &"dual", &"long"]: return "unregistered sword identity"
	for component in [palette.r, palette.g, palette.b, palette.a]:
		if not is_finite(component): return "nonfinite palette component"
	if silhouette not in ["diamond", "sword", "bow", "star", "crab", "lantern", "shell", "tentacles", "triangle", "crown"]: return "unregistered silhouette"
	for state in [idle, move, attack, hurt, death]:
		if state.is_empty(): return "missing visual state"
	return ""
