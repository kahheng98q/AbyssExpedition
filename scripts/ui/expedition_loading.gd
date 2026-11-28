extends CanvasLayer

const Style = preload("res://scripts/ui/guild_style.gd")
var status: Label
var stage: int = 0
var marks: Array[ColorRect] = []

func _ready() -> void:
	layer = 50 # Above gameplay/modal UI, below the App-owned DEV layer (100).
	process_mode = Node.PROCESS_MODE_ALWAYS
	var backdrop = ColorRect.new()
	backdrop.color = Style.INK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var column = VBoxContainer.new()
	column.custom_minimum_size.x = 300
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	text(column, "CHAPTER I  /  AETHERAN COAST", 10, Style.GOLD)
	text(column, "Preparing expedition", 24, Style.LIGHT)
	UITheme.ornate_divider(column)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	for index in 3:
		var mark = ColorRect.new()
		mark.custom_minimum_size = Vector2(92, 3)
		row.add_child(mark)
		marks.append(mark)
	status = text(column, "", 12, Style.TEAL)
	text(column, "WASD / arrows to move  ·  Attacks are automatic", 10, Style.MUTED)
	set_stage(0)

func text(parent: Node, value: String, font_size: int, tint: Color) -> Label:
	var label = Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_size >= 18:
		UITheme.style_title(label, font_size, tint)
	else:
		UITheme.style_label(label, font_size, tint)
	parent.add_child(label)
	return label

func set_stage(value: int) -> void:
	stage = value
	status.text = ["Saving your party…", "Preparing the coast…", "Entering the expedition…"][stage]
	for index in marks.size(): marks[index].color = Style.GOLD if index <= stage else Color("253d45")

func _input(event: InputEvent) -> void:
	# Let DEV/F9 keep its own input handling. Mouse is blocked by the backdrop,
	# while the higher debug CanvasLayer remains clickable.
	if event is InputEventKey and not (OS.has_feature("debug") and event.is_action("debug_panel_toggle")):
		get_viewport().set_input_as_handled()
