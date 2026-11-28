extends "res://scripts/ui/guild_screen.gd"

signal start_requested(hero_id: StringName, seed_value: int)
signal back_requested
signal roster_requested
var saved_seed: int = -1
var catalog: ContentCatalog
var profile: Dictionary = {}
var selected: StringName = &"aren"
var seed_edit: LineEdit
var error_label: Label
var preview: Label
var hero_buttons: Dictionary = {}

func _ready() -> void:
	build_page("The Coast Calls", "Choose who will lead the expedition", "CHAPTER I")
	var row = HBoxContainer.new()
	body.add_child(row)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(grid)
	for id in ContentCatalog.CHARACTERS:
		if (profile.is_empty() and id not in ProfileData.STARTERS + ProfileData.BONUS_STARTERS) or (not profile.is_empty() and not profile.owned.has(id)): continue
		var hero = catalog.characters[StringName(id)]
		hero_buttons[hero.id] = hero_card(grid, hero, true, Style.role(hero), hero.id == selected, func(): select_hero(hero.id))
	var preparation = Style.surface(row)
	preparation.get_parent().custom_minimum_size.x = 260
	Style.text(preparation, "AETHERAN COAST", 13, Style.GOLD)
	preview = Style.wrap(preparation, "", 12, Style.LIGHT)
	preview.custom_minimum_size.y = 40
	Style.text(preparation, "YOUR COMPANIONS", 10, Style.GOLD)
	var followers = Style.wrap(preparation, "", 11)
	followers.name = "CompanionSummary"
	Style.wrap(preparation, "A fresh beginning. Find your new path in battle.", 11)
	var advanced = action(preparation, "Expedition seed  +", func():
		seed_edit.visible = not seed_edit.visible
		if seed_edit.visible: seed_edit.grab_focus())
	advanced.tooltip_text = "Use the same seed and decisions to repeat an expedition."
	seed_edit = LineEdit.new()
	seed_edit.placeholder_text = "Random seed"
	seed_edit.text = str(saved_seed if saved_seed >= 0 else randi_range(0, 2147483647))
	seed_edit.max_length = 10
	seed_edit.tooltip_text = "Whole decimal number, 0–2147483647"
	seed_edit.visible = false
	preparation.add_child(seed_edit)
	error_label = Style.text(body, "", 11, Color(1, 0.62, 0.5))
	action(footer, "Start Expedition", request_start, true)
	action(footer, "Manage party", func(): roster_requested.emit())
	action(footer, "Back", func(): back_requested.emit())
	help_button(footer)
	select_hero(selected)
	hero_buttons[selected].grab_focus()
	enter_page()

func select_hero(id_value: StringName) -> void:
	if not hero_buttons.has(id_value): return
	selected = id_value
	preview.text = catalog.characters[id_value].display_name + "\n" + catalog.characters[id_value].description
	var ids = profile.get("companions", []).filter(func(id): return id != String(selected))
	find_child("CompanionSummary", true, false).text = ", ".join(ids).capitalize() if not ids.is_empty() else "Travelling alone"
	for hero_id in hero_buttons:
		hero_buttons[hero_id].add_theme_stylebox_override("normal", UITheme.panel_box("selected", 5, 5) if hero_id == selected else UITheme.panel_box("surface", 5, 5))

func request_start() -> void:
	var value = seed_edit.text.strip_edges()
	if value.is_empty():
		value = str(randi_range(0, 2147483647))
		seed_edit.text = value
		error_label.text = "Seed %s ready. Press Start Expedition to begin." % value
		return
	if not SeedStreams.valid_seed(value):
		seed_edit.show()
		error_label.text = "Enter a whole decimal seed from 0 to 2147483647."
		return
	start_requested.emit(selected, value.to_int())
