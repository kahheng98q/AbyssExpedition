extends "res://scripts/ui/screen.gd"

signal confirmed(offer_id: int, upgrade_id: StringName)
var run
var identity: int
var options: Array
var cards: Array[Button] = []
var submitted: bool = false
var view_identity: Dictionary = {}
var submission_valid: bool = true
var status_label: Label
var views: Array = []
var detail_buttons: Array[Button] = []
var details_open: bool = false
var detail_index: int = 0
var detail_member: int = 0
var detail_panel: PanelContainer
var detail_body: Label
var detail_title: Label
var detail_members: HBoxContainer
var detail_origin: Control
var detail_close: Button

func can_submit() -> bool:
	return submission_valid and not submitted

func refresh_context() -> void:
	submission_valid = ProgressionProjection.valid_options(options, run.catalog.all_level_offers(), 3)
	views.clear()
	for card in cards:
		var view = ProgressionProjection.upgrade_view(run, card.definition.id)
		views.append(view)
		card.view = view
		card.disabled = submitted or not submission_valid or details_open
		card.refresh_view()
	for action in detail_buttons: action.disabled = submitted or details_open
	if is_instance_valid(status_label):
		status_label.text = "RUN Lv15: class ascension / this expedition only" if submission_valid else "Invalid choice data / submission disabled."
	if details_open: show_member(detail_member)

func reject_submission(reason: String) -> void:
	submitted = false
	refresh_context()
	status_label.text = reason
	if not cards.is_empty() and not cards[0].disabled: cards[0].grab_focus()

func _ready() -> void:
	build(576)
	var compact_box = panel.get_theme_stylebox("panel").duplicate()
	compact_box.content_margin_top = 8
	compact_box.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", compact_box)
	get_child(1).offset_bottom = -float(get_meta("progression_ribbon_reserve", 28))
	column.add_theme_constant_override("separation", 3)
	title("Power Awakens", 24, ProgressionStyle.GOLD, false)
	label("RUN LV %d   /   Choose one · this expedition only" % run.progression.level, 10, UITheme.MUTED)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for i in options.size():
		var definition = run.catalog.level_offer_definition(options[i])
		if definition == null: continue
		var group = VBoxContainer.new()
		group.add_theme_constant_override("separation", 2)
		group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(group)
		var item = preload("res://scripts/ui/upgrade_card.gd").new()
		item.definition = definition
		item.rank = run.progression.stacks.get(definition.id, 0)
		item.slot = i
		item.melee = run.hero.profession.weapon.mode == &"arc"
		item.pressed.connect(choose.bind(i))
		group.add_child(item)
		cards.append(item)
		var details = Button.new()
		details.text = "Details / I"
		details.custom_minimum_size.y = 22
		details.add_theme_font_size_override("font_size", 10)
		details.pressed.connect(func(): open_details(i, details))
		group.add_child(details)
		detail_buttons.append(details)
		if i == 0: item.grab_focus()
	label("1 / 2 / 3 · Arrows + Enter · I: details · Click to claim", 10, ProgressionStyle.MUTED)
	status_label = label("", 9, ProgressionStyle.TEXT)
	build_details()
	refresh_context()

func choose(index: int) -> void:
	if details_open or not can_submit() or Time.get_ticks_msec() < armed_at or index < 0 or index >= options.size(): return
	submitted = true
	for card in cards: card.disabled = true
	for action in detail_buttons: action.disabled = true
	confirmed.emit(identity, options[index])

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and Time.get_ticks_msec() >= armed_at:
		if details_open:
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_I:
			for i in cards.size():
				if cards[i].has_focus() or detail_buttons[i].has_focus():
					open_details(i, get_viewport().gui_get_focus_owner())
					get_viewport().set_input_as_handled()
					return
		var index = event.keycode - KEY_1
		if index >= 0 and index < options.size():
			get_viewport().set_input_as_handled()
			choose(index)

func build_details() -> void:
	detail_panel = PanelContainer.new()
	detail_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_panel.offset_left = 28
	detail_panel.offset_right = -28
	detail_panel.offset_top = 24
	detail_panel.offset_bottom = -35
	detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	detail_panel.add_theme_stylebox_override("panel", UITheme.panel_box("ornate", 16, 12))
	add_child(detail_panel)
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	detail_panel.add_child(content)
	detail_title = Label.new()
	UITheme.style_title(detail_title, 20, ProgressionStyle.GOLD)
	content.add_child(detail_title)
	UITheme.ornate_divider(content)
	detail_members = HBoxContainer.new()
	content.add_child(detail_members)
	detail_body = Label.new()
	detail_body.add_theme_font_size_override("font_size", 11)
	detail_body.add_theme_color_override("font_color", ProgressionStyle.TEXT)
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(detail_body)
	detail_close = Button.new()
	detail_close.text = "Back to choices / Esc"
	detail_close.pressed.connect(close_details)
	content.add_child(detail_close)
	detail_panel.hide()

func open_details(index: int, origin: Control = null) -> void:
	if submitted or index < 0 or index >= views.size(): return
	details_open = true
	detail_index = index
	detail_origin = origin if origin != null else cards[index]
	var detail_def = run.catalog.level_offer_definition(views[index].upgrade_id)
	detail_title.text = (detail_def.label if detail_def != null else String(views[index].upgrade_id)) + " / Details"
	for child in detail_members.get_children():
		detail_members.remove_child(child)
		child.queue_free()
	for i in views[index].members.size():
		var action = Button.new()
		action.text = views[index].members[i].name
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.pressed.connect(show_member.bind(i))
		detail_members.add_child(action)
	for card in cards: card.disabled = true
	for action in detail_buttons: action.disabled = true
	detail_panel.show()
	show_member(0)
	detail_close.grab_focus()

func show_member(index: int) -> void:
	if not details_open or index < 0 or index >= views[detail_index].members.size(): return
	detail_member = index
	var comparison = views[detail_index].members[index]
	detail_body.text = comparison.name + " / " + ("Affected" if comparison.applicable else comparison.reason) + "\n" + "\n".join(comparison.lines) + "\n\n" + "\n".join(comparison.conditions) + "\nThis expedition only."

func close_details() -> void:
	details_open = false
	detail_panel.hide()
	refresh_context()
	if is_instance_valid(detail_origin): detail_origin.grab_focus()

func _input(event: InputEvent) -> void:
	if details_open and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_details()
		get_viewport().set_input_as_handled()
