extends "res://scripts/ui/guild_screen.gd"

signal start_requested(hero_id: StringName, seed_value: int)
signal back_requested
signal roster_requested
var saved_seed: int = -1
var catalog: ContentCatalog
var profile: Dictionary = {}
var selected: StringName = &"aren"
var active_tab: String = "heroes"
var grid: GridContainer
var tab_heroes_btn: Button
var tab_abyss_btn: Button
var seed_edit: LineEdit
var error_label: Label
var preview: Label
var stats_label: Label
var passive_label: Label
var dash_label: Label
var hero_buttons: Dictionary = {}

const WEAPON_LABELS := {
	&"arc": "Melee Cleave Arc",
	&"straight": "Straight Arrow Volley",
	&"homing": "Homing Arcane Bolts",
}

const DASH_BLURBS := {
	&"blade_lunge": "Space Dash: Blade Lunge · Forward cleave with i-frames",
	&"evasive_vault": "Space Dash: Evasive Vault · Backstep + 3-arrow fan",
	&"phase_blink": "Space Dash: Phase Blink · Teleport + dual shockwave",
}

func _ready() -> void:
	active_tab = "abyss" if ProfileData.is_abyss(String(selected)) else "heroes"
	build_page("The Coast Calls", "Choose who will lead the expedition", "CHAPTER I")
	var tabs_row = HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	body.add_child(tabs_row)
	tab_heroes_btn = action(tabs_row, "Guild Heroes", func(): _switch_tab("heroes"))
	tab_heroes_btn.name = "TabHeroes"
	tab_heroes_btn.custom_minimum_size.y = 22
	tab_abyss_btn = action(tabs_row, "Abyss Enemies", func(): _switch_tab("abyss"))
	tab_abyss_btn.name = "TabAbyss"
	tab_abyss_btn.custom_minimum_size.y = 22
	var row = HBoxContainer.new()
	body.add_child(row)
	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(grid)
	var preparation = Style.surface(row)
	preparation.get_parent().custom_minimum_size.x = 250
	preparation.add_theme_constant_override("separation", 3)
	Style.text(preparation, "AETHERAN COAST", 12, Style.GOLD)
	preview = Style.wrap(preparation, "", 11, Style.LIGHT)
	stats_label = Style.text(preparation, "", 10, Style.TEAL)
	passive_label = Style.wrap(preparation, "", 9, Style.MUTED)
	dash_label = Style.wrap(preparation, "", 9, UITheme.GOLD)
	var seed_row = HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 4)
	preparation.add_child(seed_row)
	var advanced = action(seed_row, "Expedition seed  +", func():
		seed_edit.visible = not seed_edit.visible
		if seed_edit.visible: seed_edit.grab_focus())
	advanced.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	advanced.custom_minimum_size.y = 24
	advanced.tooltip_text = "Use the same seed and decisions to repeat an expedition."
	var reroll = action(seed_row, "Randomize", _randomize_seed)
	reroll.name = "RandomizeSeed"
	reroll.custom_minimum_size = Vector2(78, 24)
	reroll.tooltip_text = "Roll a fresh expedition seed immediately."
	seed_edit = LineEdit.new()
	seed_edit.placeholder_text = "Random seed"
	seed_edit.text = str(saved_seed if saved_seed >= 0 else randi_range(0, 2147483647))
	seed_edit.max_length = 10
	seed_edit.tooltip_text = "Whole decimal number, 0–2147483647"
	seed_edit.visible = false
	preparation.add_child(seed_edit)
	error_label = Style.text(body, "", 10, Color(1, 0.62, 0.5))
	action(footer, "Start Expedition", request_start, true)
	action(footer, "Manage heroes", func(): roster_requested.emit())
	action(footer, "Back", func(): back_requested.emit())
	help_button(footer)
	_rebuild_grid()
	select_hero(selected)
	if hero_buttons.has(selected): hero_buttons[selected].grab_focus()
	enter_page()

func _is_owned_for_selection(id: String) -> bool:
	if profile.is_empty():
		return id in ProfileData.STARTERS + ProfileData.BONUS_STARTERS
	return profile.owned.has(id)

func _switch_tab(tab_name: String) -> void:
	if active_tab == tab_name: return
	active_tab = tab_name
	_rebuild_grid()
	if not hero_buttons.has(selected) and not hero_buttons.is_empty():
		select_hero(hero_buttons.keys()[0])
	else:
		select_hero(selected)
	if hero_buttons.has(selected):
		hero_buttons[selected].grab_focus()

func _rebuild_grid() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	hero_buttons.clear()
	var is_abyss_tab: bool = active_tab == "abyss"
	tab_heroes_btn.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 8, 3) if not is_abyss_tab else UITheme.panel_box("surface", 8, 3))
	tab_abyss_btn.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 8, 3) if is_abyss_tab else UITheme.panel_box("surface", 8, 3))
	var ids: Array = ContentCatalog.ENEMY_CHARACTERS if is_abyss_tab else ContentCatalog.HERO_CHARACTERS
	for id in ids:
		if not _is_owned_for_selection(id): continue
		var hero = catalog.characters[StringName(id)]
		var card := hero_card(grid, hero, true, Style.role(hero), hero.id == selected, func(): select_hero(hero.id))
		card.custom_minimum_size = Vector2(78, 86)
		hero_buttons[hero.id] = card

func _randomize_seed() -> void:
	var fresh := str(randi_range(0, 2147483647))
	seed_edit.text = fresh
	error_label.add_theme_color_override("font_color", Style.TEAL)
	error_label.text = "New seed ready: %s" % fresh

func select_hero(id_value: StringName) -> void:
	if not hero_buttons.has(id_value): return
	selected = id_value
	var hero: CharacterDefinition = catalog.characters[id_value]
	var prof: ProfessionDefinition = hero.base_profession
	var wmode: StringName = prof.weapon.mode if prof.weapon != null else &"arc"
	preview.text = "%s  ·  %s" % [hero.display_name, String(WEAPON_LABELS.get(wmode, String(prof.id).capitalize()))]
	var st = CharacterFactory.progression_stats(hero, prof, 1)
	stats_label.text = "HP %d  ·  ATK %d  ·  SPD %d" % [st.max_health, st.damage, st.speed]
	passive_label.text = "Passive: " + Style.passive_text(hero)
	dash_label.text = String(DASH_BLURBS.get(prof.dash_policy, "Space Dash: Combat Dash · Evasive burst with i-frames"))
	for hero_id in hero_buttons:
		hero_buttons[hero_id].add_theme_stylebox_override("normal", UITheme.panel_box("selected", 5, 5) if hero_id == selected else UITheme.panel_box("surface", 5, 5))

func request_start() -> void:
	var value = seed_edit.text.strip_edges()
	if value.is_empty():
		value = str(randi_range(0, 2147483647))
		seed_edit.text = value
		error_label.add_theme_color_override("font_color", Style.TEAL)
		error_label.text = "Seed %s ready. Press Start Expedition to begin." % value
		return
	if not SeedStreams.valid_seed(value):
		seed_edit.show()
		error_label.add_theme_color_override("font_color", Color(1, 0.62, 0.5))
		error_label.text = "Enter a whole decimal seed from 0 to 2147483647."
		return
	start_requested.emit(selected, value.to_int())
