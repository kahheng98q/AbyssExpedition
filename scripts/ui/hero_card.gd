extends Button

const Style = preload("res://scripts/ui/guild_style.gd")
var hero_id: String = ""
var owned: bool = false
var chosen: bool = false
var portrait_scale: float = 1.0

func setup(hero: CharacterDefinition, is_owned: bool, badge: String = "", selected: bool = false) -> void:
	hero_id = String(hero.id)
	owned = is_owned
	chosen = selected
	name = "Hero_" + hero_id
	tooltip_text = hero.display_name + " · " + String(hero.base_profession.id).capitalize() + "\n" + hero.description + "\n" + ("Owned" if owned else Style.route(hero))
	custom_minimum_size = Vector2(88, 94)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var normal_box := UITheme.panel_box("selected", 5, 5) if selected else UITheme.panel_box("surface", 5, 5)
	if not owned and not selected:
		normal_box.modulate_color = Color(0.76, 0.80, 0.86)
	add_theme_stylebox_override("normal", normal_box)
	var hover_box := UITheme.panel_box("selected", 5, 5)
	hover_box.modulate_color = Color("fff5dc") if selected else Color("d7e8ee")
	add_theme_stylebox_override("hover", hover_box)
	add_theme_stylebox_override("pressed", UITheme.panel_box("selected", 5, 5))
	var stack = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 5
	stack.offset_top = 4
	stack.offset_right = -5
	stack.offset_bottom = -4
	stack.add_theme_constant_override("separation", 0)
	add_child(stack)
	var top = Style.text(stack, badge if not badge.is_empty() else (Style.role(hero) if owned else "LOCKED"), 9, Style.GOLD if selected else Style.MUTED)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var portrait = illustration(hero, 40, portrait_scale)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not owned: portrait.modulate = Color(0.43, 0.49, 0.55)
	stack.add_child(portrait)
	var title = Style.text(stack, hero.display_name, 12, Style.LIGHT if owned else Style.MUTED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var state = Style.text(stack, "Owned" if owned else ("Rescue" if hero.acquisition_route == "story" else "Summon"), 9, Style.TEAL if owned else Style.MUTED)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func illustration(hero: CharacterDefinition, height: int = 72, magnification: float = 2.0) -> Control:
	var viewport = Control.new()
	viewport.custom_minimum_size = Vector2(64, height)
	viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.clip_contents = true
	if hero.portrait != null:
		var image = TextureRect.new()
		image.texture = hero.portrait
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		viewport.add_child(image)
		viewport.resized.connect(func():
			var source_size: Vector2 = hero.portrait.get_size()
			var factor: float = maxf(1, floorf(minf(viewport.size.x / source_size.x, viewport.size.y / source_size.y)))
			image.size = source_size * factor
			image.position = ((viewport.size - image.size) / 2).floor())
	else:
		# Reuse the project's actual hero scene/pose. The actor has only a local
		# presentation clock and no run coordinator, physics tick or save access.
		var actor = load("res://scenes/actors/hero.tscn").instantiate()
		actor.setup(hero, 0, {"clock": RunClock.new()}, true)
		actor.scale = Vector2.ONE * magnification
		viewport.add_child(actor)
		viewport.resized.connect(func(): actor.position = Vector2(floorf(viewport.size.x / 2), floorf(viewport.size.y * 0.58)))
	return viewport
