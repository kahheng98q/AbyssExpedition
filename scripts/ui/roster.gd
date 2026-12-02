extends "res://scripts/ui/guild_screen.gd"

signal confirmed(active: String, companions: Array)
signal promotion_requested(hero: String)
signal back_requested
var catalog: ContentCatalog
var payload: Dictionary = ProfileData.fresh()
var active: String
var companions: Array
var inspected: String = ""
var active_tab: String = "heroes"
var collection_mode: bool = false
var error_label: Label

func _ready() -> void:
	active = payload.active
	companions = []
	inspected = active
	active_tab = "abyss" if ProfileData.is_abyss(active) else "heroes"
	rebuild()

func rebuild(focus_name: String = "") -> void:
	clear_page()
	var is_abyss_tab: bool = active_tab == "abyss"
	var tab_ids: Array = ContentCatalog.ENEMY_CHARACTERS if is_abyss_tab else ContentCatalog.HERO_CHARACTERS
	if not tab_ids.has(inspected):
		inspected = tab_ids[0]
	build_page("Guild Chronicle" if collection_mode else "Your Roster", "Choose a hero or awakened Abyss unit to lead", "%d / %d unlocked" % [payload.owned.size(), ContentCatalog.CHARACTERS.size()])
	var tabs_row = HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	body.add_child(tabs_row)
	var heroes_tab := action(tabs_row, "Guild Heroes (%d)" % ContentCatalog.HERO_CHARACTERS.size(), func():
		active_tab = "heroes"
		if not ContentCatalog.HERO_CHARACTERS.has(inspected): inspected = active if not ProfileData.is_abyss(active) else "aren"
		rebuild("TabHeroes"))
	heroes_tab.name = "TabHeroes"
	heroes_tab.custom_minimum_size.y = 22
	heroes_tab.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 8, 3) if not is_abyss_tab else UITheme.panel_box("surface", 8, 3))
	var abyss_tab := action(tabs_row, "Abyss Enemies (%d)" % ContentCatalog.ENEMY_CHARACTERS.size(), func():
		active_tab = "abyss"
		if not ContentCatalog.ENEMY_CHARACTERS.has(inspected): inspected = active if ProfileData.is_abyss(active) else ContentCatalog.ENEMY_CHARACTERS[0]
		rebuild("TabAbyss"))
	abyss_tab.name = "TabAbyss"
	abyss_tab.custom_minimum_size.y = 22
	abyss_tab.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 8, 3) if is_abyss_tab else UITheme.panel_box("surface", 8, 3))
	var row = HBoxContainer.new()
	body.add_child(row)
	var grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(grid)
	for id in tab_ids:
		var badge = "ACTIVE" if active == id else ""
		var card := hero_card(grid, catalog.characters[StringName(id)], payload.owned.has(id), badge, inspected == id, func(): inspected = id; rebuild("Hero_" + id))
		card.custom_minimum_size = Vector2(78, 86)
	var detail = Style.surface(row)
	detail.get_parent().custom_minimum_size.x = 250
	var hero = catalog.characters[StringName(inspected)]
	Style.text(detail, hero.display_name + "  /  " + String(hero.base_profession.id).capitalize(), 17, UITheme.VIOLET if hero.faction == &"abyss" else Style.GOLD)
	Style.wrap(detail, hero.description)
	var stats = CharacterFactory.progression_stats(hero, hero.base_profession, 1)
	Style.text(detail, "HP %d     ATK %d     SPEED %d" % [stats.max_health, stats.damage, stats.speed], 11, Style.TEAL)
	Style.wrap(detail, Style.passive_text(hero), 10, Style.LIGHT)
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
	var active_name: String = catalog.characters[StringName(active)].display_name if catalog.characters.has(StringName(active)) else active.capitalize()
	error_label = Style.text(body, "Active leader: %s" % active_name, 10, Style.TEAL)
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
