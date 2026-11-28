extends "res://scripts/ui/guild_screen.gd"

signal expedition_requested
signal roster_requested
signal collection_requested
signal recruitment_requested
signal quit_requested
var catalog: ContentCatalog
var payload: Dictionary = ProfileData.fresh()

func _ready() -> void:
	build_page("Tidewatch", "The Guild  ·  A light against the deep", "%d tickets   ·   %d tokens" % [payload.tickets, payload.tokens])
	var upper = HBoxContainer.new()
	body.add_child(upper)
	var company = Style.surface(upper, Color(0.07, 0.12, 0.16, 0.85))
	company.get_parent().size_flags_stretch_ratio = 1.1
	company.add_theme_constant_override("separation", 0)
	var party = HBoxContainer.new()
	company.add_child(party)
	for id in [payload.active] + payload.companions:
		var hero = catalog.characters[StringName(id)]
		var slot = VBoxContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		party.add_child(slot)
		slot.add_child(Card.illustration(hero, 64, 2.0))
		var caption = Style.text(slot, hero.display_name + (" · Leader" if id == payload.active else ""), 10, Style.LIGHT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action(company, "Heroes  /  Manage party", func(): roster_requested.emit())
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
	Style.text(voyage, "Chapter cleared · Sail again" if payload.chapters.coast else "The Hierophant awaits.", 11)
	var start = action(voyage, "Begin Expedition   >", func(): expedition_requested.emit(), true)
	start.custom_minimum_size.y = 32
	start.grab_focus()
	var collection_header = HBoxContainer.new()
	body.add_child(collection_header)
	Style.text(collection_header, "GUILD CHRONICLE", 10, Style.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.text(collection_header, "%d / %d heroes" % [payload.owned.size(), ContentCatalog.CHARACTERS.size()], 10, Style.MUTED)
	var gallery = HBoxContainer.new()
	body.add_child(gallery)
	for id in ContentCatalog.CHARACTERS:
		var hero = catalog.characters[StringName(id)]
		var card = hero_card(gallery, hero, payload.owned.has(id), "", false, func(): show_hero(hero, payload.owned.has(id)))
		# Keep the seventh entry inside the existing 640px collection shelf.
		card.custom_minimum_size.x = 76
	action(footer, "Collection", func(): collection_requested.emit())
	action(footer, "Recruitment", func(): recruitment_requested.emit())
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	help_button(footer)
	action(footer, "Quit", func(): quit_requested.emit())
	enter_page()
