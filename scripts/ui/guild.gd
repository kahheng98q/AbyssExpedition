extends "res://scripts/ui/guild_screen.gd"

signal expedition_requested
signal roster_requested
signal collection_requested
signal recruitment_requested
signal settings_requested
signal quit_requested
var catalog: ContentCatalog
var payload: Dictionary = ProfileData.fresh()
var chronicle_tab: String = "heroes"
var gallery: HBoxContainer
var chronicle_title: Label
var chronicle_count: Label
var tab_guild_btn: Button
var tab_abyss_btn: Button

func _ready() -> void:
	build_page("Tidewatch", "The Guild  ·  A light against the deep", "%d tickets   ·   %d tokens" % [payload.tickets, payload.tokens])
	var upper = HBoxContainer.new()
	body.add_child(upper)
	var company = Style.surface(upper, Color(0.07, 0.12, 0.16, 0.85))
	company.get_parent().size_flags_stretch_ratio = 1.1
	company.add_theme_constant_override("separation", 0)
	var party = HBoxContainer.new()
	company.add_child(party)
	var active_hero = catalog.characters[StringName(payload.active)]
	var slot = VBoxContainer.new()
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party.add_child(slot)
	slot.add_child(Card.illustration(active_hero, 64, 2.0))
	var caption = Style.text(slot, active_hero.display_name + " · Active", 10, Style.LIGHT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action(company, "Heroes  /  Select hero", func(): roster_requested.emit())
	var voyage = Style.surface(upper, Color(0.09, 0.17, 0.20, 0.92))
	var shore = TextureRect.new()
	shore.texture = preload("res://assets/world/coast-0.png")
	shore.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shore.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shore.modulate = Color(0.4, 0.65, 0.65, 0.32)
	shore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voyage.get_parent().add_child(shore)
	voyage.get_parent().move_child(shore, 0)
	voyage.get_parent().clip_contents = true
	Style.text(voyage, "I  /  AETHERAN COAST", 10, Style.TEAL)
	Style.text(voyage, "Beyond the tide", 21, Style.LIGHT)
	var rec_summary: String = RunRecords.summary_line(ContentCatalog.CHARACTERS.size())
	var status_prefix: String = "Chapter cleared" if payload.chapters.coast else "The Hierophant awaits"
	Style.text(voyage, "%s  ·  %s" % [status_prefix, rec_summary] if not rec_summary.begins_with("No expeditions") else ("%s · Sail again" % status_prefix if payload.chapters.coast else "The Hierophant awaits."), 10, Style.LIGHT)
	var start = action(voyage, "Begin Expedition   >", func(): expedition_requested.emit(), true)
	start.custom_minimum_size.y = 32
	start.grab_focus()
	var collection_header = HBoxContainer.new()
	collection_header.add_theme_constant_override("separation", 6)
	body.add_child(collection_header)
	chronicle_title = Style.text(collection_header, "GUILD CHRONICLE", 10, Style.GOLD)
	chronicle_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_guild_btn = _make_tab(collection_header, "TabGuild", "Guild", func(): _set_chronicle_tab("heroes"))
	tab_abyss_btn = _make_tab(collection_header, "TabAbyss", "Abyss", func(): _set_chronicle_tab("abyss"))
	chronicle_count = Style.text(collection_header, "", 10, Style.MUTED)
	gallery = HBoxContainer.new()
	body.add_child(gallery)
	_rebuild_gallery()
	action(footer, "Collection", func(): collection_requested.emit())
	action(footer, "Recruitment", func(): recruitment_requested.emit())
	var settings_btn = action(footer, "Settings", func(): settings_requested.emit())
	settings_btn.name = "SettingsButton"
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	help_button(footer)
	action(footer, "Quit", func(): quit_requested.emit())
	enter_page()

func _make_tab(parent: Node, btn_name: String, label_text: String, callback: Callable) -> Button:
	var btn := action(parent, label_text, callback)
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(54, 18)
	btn.add_theme_font_size_override("font_size", 10)
	return btn

func _set_chronicle_tab(tab_name: String) -> void:
	if chronicle_tab == tab_name: return
	chronicle_tab = tab_name
	_rebuild_gallery()

func _rebuild_gallery() -> void:
	for child in gallery.get_children():
		gallery.remove_child(child)
		child.queue_free()
	var is_abyss_tab: bool = chronicle_tab == "abyss"
	var ids: Array = ContentCatalog.ENEMY_CHARACTERS if is_abyss_tab else ContentCatalog.HERO_CHARACTERS
	var owned_in_tab: int = 0
	for id in ids:
		if payload.owned.has(id): owned_in_tab += 1
	chronicle_title.text = "ABYSS BESTIARY" if is_abyss_tab else "GUILD CHRONICLE"
	chronicle_title.add_theme_color_override("font_color", UITheme.VIOLET if is_abyss_tab else Style.GOLD)
	chronicle_count.text = "%d / %d %s" % [owned_in_tab, ids.size(), "abyss" if is_abyss_tab else "heroes"]
	tab_guild_btn.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 4, 2) if not is_abyss_tab else UITheme.panel_box("surface", 4, 2))
	tab_abyss_btn.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 4, 2) if is_abyss_tab else UITheme.panel_box("surface", 4, 2))
	for id in ids:
		var hero = catalog.characters[StringName(id)]
		var card = hero_card(gallery, hero, payload.owned.has(id), "", false, func(): show_hero(hero, payload.owned.has(id)))
		# Keep all seven entries cleanly inside the 640px collection shelf.
		card.custom_minimum_size.x = 76
