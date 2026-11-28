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
	companions = payload.companions.duplicate()
	inspected = active
	rebuild()

func rebuild(focus_name: String = "") -> void:
	clear_page()
	build_page("Guild Chronicle" if collection_mode else "Your Company", "Choose a hero to discover their story", "%d / %d heroes" % [payload.owned.size(), ContentCatalog.CHARACTERS.size()])
	var row = HBoxContainer.new()
	body.add_child(row)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(grid)
	for id in ContentCatalog.CHARACTERS:
		var badge = "LEADER" if active == id else ("COMPANION" if companions.has(id) else "")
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
		var leader = action(detail, "Leading the party" if active == inspected else "Make leader", func():
			active = inspected
			companions.erase(inspected)
			rebuild("Hero_" + inspected))
		leader.disabled = active == inspected
		var follower = action(detail, "Remove companion" if companions.has(inspected) else "Add companion", func():
			if companions.has(inspected): companions.erase(inspected)
			elif companions.size() < 2: companions.append(inspected)
			rebuild("Hero_" + inspected))
		follower.disabled = active == inspected or (companions.size() >= 2 and not companions.has(inspected))
		follower.tooltip_text = "Choose up to two companions. Remove one before adding another."
		action(detail, "Preview paths", func(): promotion_requested.emit(inspected))
	else:
		Style.wrap(detail, "Not yet recruited", 12, Style.MUTED)
	error_label = Style.text(body, "Leader: %s   ·   Companions: %s" % [active.capitalize(), ", ".join(companions).capitalize() if not companions.is_empty() else "None"], 10, Style.TEAL)
	var save = action(footer, "Save party & prepare", func():
		var why = ProfileValidator.party(payload, active, companions)
		if why != "": error_label.text = why
		else: confirmed.emit(active, companions), true)
	action(footer, "Cancel", func(): back_requested.emit())
	help_button(footer)
	if focus_name.is_empty(): save.grab_focus()
	else:
		var target = find_child(focus_name, true, false)
		if target != null: target.grab_focus()
