extends "res://scripts/ui/guild_screen.gd"

signal confirmed(active: String, companions: Array)
signal promotion_requested(hero: String)
signal back_requested
var catalog: ContentCatalog
var payload: Dictionary = ProfileData.fresh()
var active: String
var companions: Array
var inspected: String = ""
var collection_mode: bool = false
var error_label: Label

func _ready() -> void:
	active = payload.active
	companions = []
	inspected = active
	rebuild()

func rebuild(focus_name: String = "") -> void:
	clear_page()
	build_page("Guild Chronicle" if collection_mode else "Your Heroes", "Choose a hero to discover their story", "%d / %d heroes" % [payload.owned.size(), ContentCatalog.CHARACTERS.size()])
	var row = HBoxContainer.new()
	body.add_child(row)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(grid)
	for id in ContentCatalog.CHARACTERS:
		var badge = "ACTIVE" if active == id else ""
		hero_card(grid, catalog.characters[StringName(id)], payload.owned.has(id), badge, inspected == id, func(): inspected = id; rebuild("Hero_" + id))
	var detail = Style.surface(row)
	detail.get_parent().custom_minimum_size.x = 274
	var hero = catalog.characters[StringName(inspected)]
	Style.text(detail, hero.display_name + "  /  " + String(hero.base_profession.id).capitalize(), 17, Style.GOLD)
	Style.wrap(detail, hero.description)
	var stats = hero.base_profession.starting_stats
	Style.text(detail, "HP %d     ATK %d     SPEED %d" % [stats.max_health, stats.damage, stats.speed], 11, Style.TEAL)
	action(detail, "Hero details", func(): show_hero(hero, payload.owned.has(inspected)))
	if payload.owned.has(inspected):
		var leader = action(detail, "Selected hero" if active == inspected else "Select hero", func():
			active = inspected
			companions = []
			rebuild("Hero_" + inspected))
		leader.disabled = active == inspected
		action(detail, "Preview paths", func(): promotion_requested.emit(inspected))
	else:
		Style.wrap(detail, "Not yet recruited", 12, Style.MUTED)
	error_label = Style.text(body, "Active hero: %s" % active.capitalize(), 10, Style.TEAL)
	var save = action(footer, "Save hero & prepare", func():
		var why = ProfileValidator.party(payload, active, [])
		if why != "": error_label.text = why
		else: confirmed.emit(active, []), true)
	action(footer, "Cancel", func(): back_requested.emit())
	help_button(footer)
	if focus_name.is_empty(): save.grab_focus()
	else:
		var target = find_child(focus_name, true, false)
		if target != null: target.grab_focus()
