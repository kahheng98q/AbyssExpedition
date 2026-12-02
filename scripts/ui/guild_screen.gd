extends "res://scripts/ui/screen.gd"

const Style = preload("res://scripts/ui/guild_style.gd")
const Card = preload("res://scripts/ui/hero_card.gd")
const Backdrop = preload("res://scripts/ui/guild_backdrop.gd")
var body: VBoxContainer
var footer: HBoxContainer
var content_scroll: ScrollContainer
var modal: Control
var modal_focus: Control
var suspended_focus: Dictionary = {}

func clear_page() -> void:
	close_modal()
	for child in get_children():
		remove_child(child)
		child.queue_free()

func build_page(title: String, subtitle: String, balance: String = "") -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Style.make_theme()
	armed_at = Time.get_ticks_msec() + 180
	var background = Backdrop.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right"]: margin.add_theme_constant_override("margin_" + edge, 14)
	for edge in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + edge, 10)
	add_child(margin)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	margin.add_child(panel)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	var header = HBoxContainer.new()
	column.add_child(header)
	var identity = VBoxContainer.new()
	identity.add_theme_constant_override("separation", 0)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(identity)
	Style.text(identity, title, 24, Style.LIGHT)
	Style.text(identity, subtitle, 10, Style.MUTED)
	var wallet = Style.text(header, balance, 11, Style.GOLD)
	wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet.custom_minimum_size.x = 125
	# Leave the App-owned DEV corner unobstructed.
	wallet.add_theme_constant_override("outline_size", 2)
	UITheme.ornate_divider(column)
	content_scroll = ScrollContainer.new()
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.follow_focus = true
	column.add_child(content_scroll)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.add_child(body)
	footer = HBoxContainer.new()
	column.add_child(footer)

func action(parent: Node, title: String, callback: Callable, primary: bool = false) -> Button:
	return Style.action(parent, title, func():
		if Time.get_ticks_msec() >= armed_at: callback.call(), primary)

func hero_card(parent: Node, hero: CharacterDefinition, owned: bool, badge: String, selected: bool, callback: Callable) -> Button:
	var item = Card.new()
	item.setup(hero, owned, badge, selected)
	parent.add_child(item)
	item.pressed.connect(func():
		if Time.get_ticks_msec() >= armed_at: callback.call())
	return item

func enter_page() -> void:
	# Initial fade is cosmetic; input and focus stay live throughout it.
	column.modulate.a = 0
	create_tween().tween_property(column, "modulate:a", 1.0, 0.16)

func help_button(parent: Node) -> void:
	action(parent, "?", func(): show_help()).tooltip_text = "Expedition rules and controls"

func show_help() -> void:
	var content = open_modal()
	Style.text(content, "The Expedition Oath", 20, Style.GOLD)
	UITheme.ornate_divider(content)
	Style.wrap(content, "Solo Hero & Ascension: Begin each run at Lv1. Equip up to 4 auto-cast Active Skills (Lv5 unlocks Mastery) and choose a Lv15 class branch. Run builds reset on finish.")
	Style.wrap(content, "Combat Dash & Astral Wheel: Press Space (or Gamepad A/RB) for your class Combat Dash with brief i-frames. Kills charge the Astral Wheel for Hero Limit Breaks and droppable Relics.")
	Style.wrap(content, "Abyss & Rewards: Press C for Corruption thresholds. Earn 1 ticket at 5:00 and 2 for defeating the 9:00 Boss. Rescue Sera at 4:00 (hold circle 30s; repeat rescues grant +1 ticket).")
	Style.wrap(content, "Controls: WASD / Arrows / Left Stick to move · 1-3 or Enter to pick upgrades · Esc / Start pauses (inspect build & Settings).")
	action(content, "Return", close_modal).grab_focus()

func open_modal() -> VBoxContainer:
	close_modal()
	modal_focus = get_viewport().gui_get_focus_owner()
	for item in find_children("*", "Control", true, false):
		if item.focus_mode != Control.FOCUS_NONE:
			suspended_focus[item] = item.focus_mode
			item.focus_mode = Control.FOCUS_NONE
	var shade = ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.06, 0.96)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	modal = shade
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var modal_panel = PanelContainer.new()
	modal_panel.custom_minimum_size.x = 440
	modal_panel.add_theme_stylebox_override("panel", UITheme.panel_box("ornate", 16, 12))
	center.add_child(modal_panel)
	var content = VBoxContainer.new()
	modal_panel.add_child(content)
	return content

func close_modal() -> void:
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()
	modal = null
	for item in suspended_focus:
		if is_instance_valid(item): item.focus_mode = suspended_focus[item]
	suspended_focus.clear()
	if is_instance_valid(modal_focus): modal_focus.grab_focus()
	modal_focus = null

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(modal) and event.is_action_pressed("ui_cancel"):
		close_modal()
		get_viewport().set_input_as_handled()

func show_hero(hero: CharacterDefinition, owned: bool) -> void:
	var content = open_modal()
	var row = HBoxContainer.new()
	content.add_child(row)
	row.add_child(Card.illustration(hero, 72, 2.0))
	var title = VBoxContainer.new()
	row.add_child(title)
	Style.text(title, hero.display_name, 24, Style.GOLD)
	Style.text(title, String(hero.base_profession.id).capitalize() + (" · Owned" if owned else " · Locked"), 12, Style.TEAL)
	Style.wrap(content, hero.description)
	Style.wrap(content, Style.route(hero))
	var stats = CharacterFactory.progression_stats(hero, hero.base_profession, 1)
	var hrec: Dictionary = RunRecords.hero_record(String(hero.id))
	var rec_badge := ""
	if int(hrec.get("clears", 0)) > 0:
		rec_badge = "  ·  ★ Cleared (%s)" % RunRecords.format_ticks(int(hrec.get("best_ticks", -1)))
	elif int(hrec.get("runs", 0)) > 0:
		rec_badge = "  ·  Best %d kills" % int(hrec.get("best_kills", 0))
	Style.text(content, "HP %d   ·   Attack %d   ·   Speed %d%s" % [stats.max_health, stats.damage, stats.speed, rec_badge], 11)
	Style.wrap(content, Style.passive_text(hero), 11)
	Style.text(content, "CHOOSE YOUR PATH  /  Expedition level 15", 11, Style.GOLD)
	for branch in ProfileData.BRANCHES:
		if ProfileData.BRANCHES[branch] != String(hero.base_profession.id): continue
		var profession = load("res://data/professions/" + branch + ".tres")
		Style.wrap(content, String(branch).capitalize() + " — " + profession.description, 11)
	Style.text(content, "Begin each expedition at level 1. Promotions last for that run.", 10, Style.MUTED)
	action(content, "Return", close_modal).grab_focus()
