extends "res://scripts/ui/screen.gd"

const SwordPreview = preload("res://scripts/ui/promotion_preview.gd")
const RangedPreview = preload("res://scripts/ui/branch_preview.gd")

signal confirmed(hero: String, branch: String, revision: int)
signal canceled
var run
var catalog: ContentCatalog
var payload: Dictionary = ProfileData.fresh()
var hero_id: String = "aren"
var revision: int = 0
var selected: String = ""
var preview: Label
var confirm_button: Button
var submitted: bool = false
var branch_previews: Dictionary = {}
var host_overlay: Control
var branch_buttons: Dictionary = {}
var cancel_button: Button

func _ready() -> void:
	build_scroll(576) # Keep the protected DEV corner clear, even at integer scaling.
	column.add_theme_constant_override("separation", 2)
	var hero_def = catalog.characters[StringName(hero_id)]
	var title = label(("Ascension · " if run != null else "Class Paths · ") + hero_def.display_name, 22, ProgressionStyle.GOLD)
	UITheme.style_title(title, 22, ProgressionStyle.GOLD)
	ProgressionStyle.appear(title)
	var base = catalog.professions[StringName(ProfileData.BASES[hero_id])]
	var subtitle = label("RUN Lv15 · THIS RUN ONLY\n" + String(base.id).capitalize() + " · Choose your path", 10, UITheme.MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var header = HBoxContainer.new()
	column.remove_child(title)
	column.remove_child(subtitle)
	column.add_child(header)
	header.add_child(title)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(subtitle)
	var branches = HBoxContainer.new()
	branches.add_theme_constant_override("separation", 10)
	column.add_child(branches)
	var initial_focus: Button
	for branch in base.promotion_ids:
		var p = catalog.professions[branch]
		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		branches.add_child(row)
		var action = button(String(branch).capitalize(), select_branch.bind(String(branch)))
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.tooltip_text = p.description + "\nRetains " + String(catalog.characters[StringName(hero_id)].passive.id).capitalize()
		column.remove_child(action)
		row.add_child(action)
		branch_buttons[branch] = action
		var role = Label.new()
		role.text = ProgressionStyle.branch_role(p)
		role.add_theme_font_size_override("font_size", 10)
		role.add_theme_color_override("font_color", Color(p.visual_set.palette).lightened(0.3))
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(role)
		if base.id == &"swordsman":
			var visual = SwordPreview.new()
			visual.setup(p, hero_id, hero_def)
			visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(visual)
			branch_previews[branch] = visual
		else:
			var visual = RangedPreview.new()
			visual.setup(p, hero_def)
			visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(visual)
			branch_previews[branch] = visual
		ProgressionStyle.appear(row, 0.05 if initial_focus != null else 0.0)
		if initial_focus == null: initial_focus = action
	preview = label("Choose a path · compare its ability and starting stats.\nYour passive and acquired upgrades stay with you.", 10)
	preview.custom_minimum_size.y = 26
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_button = button("Choose a branch above", submit, true)
	confirm_button.disabled = true
	cancel_button = button("Later / HUD" if run != null else "Back to roster", cancel)
	var actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	column.remove_child(confirm_button)
	column.remove_child(cancel_button)
	column.add_child(actions)
	actions.add_child(confirm_button)
	actions.add_child(cancel_button)
	confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.custom_minimum_size.x = 135
	initial_focus.grab_focus()
	if is_instance_valid(host_overlay):
		host_overlay.visibility_changed.connect(update_occlusion)
		update_occlusion()

func select_branch(branch: String) -> void:
	if submitted: return
	selected = branch
	var p = catalog.professions[StringName(branch)]
	var base = catalog.professions[StringName(ProfileData.BASES[hero_id])]
	var hero_def: CharacterDefinition = catalog.characters[StringName(hero_id)]
	var bs: StatBlock = CharacterFactory.progression_stats(hero_def, base, 1)
	var ps: StatBlock = CharacterFactory.progression_stats(hero_def, p, 1)
	preview.text = p.description + "\nBase stats: HP %.0f > %.0f · DMG %.0f > %.0f · Reach %.0f > %.0f" % [bs.max_health, ps.max_health, bs.damage, ps.damage, bs.reach, ps.reach]
	var why = eligibility_reason(selected)
	confirm_button.text = "Ascend as " + branch.capitalize() if why.is_empty() else "Preview only / RUN Lv15 in combat"
	confirm_button.tooltip_text = why if not why.is_empty() else "This run only. Retains passive, upgrades and current HP ratio."
	confirm_button.disabled = why != ""
	for id in branch_buttons:
		var action = branch_buttons[id]
		var is_chosen: bool = String(id) == branch
		action.add_theme_stylebox_override("normal", UITheme.panel_box("selected", 8, 5) if is_chosen else UITheme.panel_box("surface", 8, 5))
		action.add_theme_color_override("font_color", ProgressionStyle.GOLD if is_chosen else ProgressionStyle.TEXT)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or Time.get_ticks_msec() < armed_at: return
	var index = event.keycode - KEY_1
	var branches = catalog.professions[StringName(ProfileData.BASES[hero_id])].promotion_ids
	if index >= 0 and index < branches.size():
		get_viewport().set_input_as_handled()
		select_branch(String(branches[index]))
		confirm_button.grab_focus()

func submit() -> void:
	if submitted or selected.is_empty() or eligibility_reason(selected) != "": return
	submitted = true
	confirm_button.disabled = true
	stop_previews()
	confirmed.emit(hero_id, selected, revision)

func stop_previews() -> void:
	for visual in branch_previews.values():
		if visual.has_method("stop"): visual.stop()

func cancel() -> void:
	stop_previews()
	canceled.emit()

func update_occlusion() -> void:
	for visual in branch_previews.values():
		if visual.has_method("set_occluded"): visual.set_occluded(is_instance_valid(host_overlay) and host_overlay.visible)

func _exit_tree() -> void:
	stop_previews()
	if is_instance_valid(host_overlay) and host_overlay.visibility_changed.is_connected(update_occlusion): host_overlay.visibility_changed.disconnect(update_occlusion)

func eligibility_reason(branch: String = "") -> String:
	var why = PromotionService.reason(run, hero_id, branch)
	if why != "": return why
	if run.choices.promotion_token < 0 or run.choices.promotion_id != revision or run.choices.promotion_hero != hero_id:
		return "Finish the current choice; reopen Promotion from the HUD."
	return ""
