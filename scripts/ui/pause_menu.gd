extends "res://scripts/ui/screen.gd"

const PixelPresentation = preload("res://scripts/combat/pixel_actor_presentation.gd")

signal resume_requested
signal settings_requested
signal abandon_requested
signal quit_requested

var run
var resume_button: Button
var confirmation: Button

func _ready() -> void:
	if run == null or run.hero == null:
		_build_compact()
	else:
		_build_inspector()

func _build_compact() -> void:
	build(360)
	title("Expedition Paused", 24, UITheme.TEAL)
	label("Combat and active time are frozen.", 11, UITheme.MUTED)
	resume_button = button("Resume", func(): resume_requested.emit(), true)
	resume_button.grab_focus()
	button("Settings…", func(): settings_requested.emit())
	confirmation = button("Abandon expedition…", confirm_abandon)
	button("Quit game", func(): quit_requested.emit())

func _build_inspector() -> void:
	build(588, "ornate")
	var compact := panel.get_theme_stylebox("panel").duplicate()
	compact.content_margin_top = 10
	compact.content_margin_bottom = 10
	compact.content_margin_left = 12
	compact.content_margin_right = 12
	panel.add_theme_stylebox_override("panel", compact)
	column.add_theme_constant_override("separation", 6)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	column.add_child(split)

	# --- Left Column: Pause Actions & Controls ---
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 186
	left.add_theme_constant_override("separation", 4)
	split.add_child(left)
	var heading := Label.new()
	UITheme.style_title(heading, 20, UITheme.TEAL)
	heading.text = "Paused"
	left.add_child(heading)
	var sub := Label.new()
	UITheme.style_label(sub, 10, UITheme.MUTED)
	sub.text = "Active time frozen · %s" % run.clock.display_time()
	left.add_child(sub)

	resume_button = _action_btn(left, "Resume", func(): resume_requested.emit(), true)
	resume_button.grab_focus()
	_action_btn(left, "Settings…", func(): settings_requested.emit(), false)
	confirmation = _action_btn(left, "Abandon expedition…", confirm_abandon, false)
	_action_btn(left, "Quit game", func(): quit_requested.emit(), false)

	UITheme.ornate_divider(left)
	var controls := Label.new()
	UITheme.style_label(controls, 9, UITheme.MUTED)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.text = "WASD / Stick: Move\nSpace / A / RB: Combat Dash\nC / Back: Abyss Details\nEsc / Start: Pause"
	left.add_child(controls)

	# --- Right Column: Live Hero Build Inspector ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UITheme.panel_box("surface", 9, 8))
	split.add_child(right_panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 5)
	right_panel.add_child(right)

	var hero = run.hero
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 8)
	right.add_child(hero_row)
	var tex: Texture2D = PixelPresentation.portrait_for(hero.definition, hero.profession.id)
	if tex != null:
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", UITheme.panel_box("selected", 2, 2))
		frame.custom_minimum_size = Vector2(36, 36)
		hero_row.add_child(frame)
		var portrait := TextureRect.new()
		portrait.texture = tex
		portrait.custom_minimum_size = Vector2(32, 32)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.add_child(portrait)

	var id_box := VBoxContainer.new()
	id_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_box.add_theme_constant_override("separation", 1)
	hero_row.add_child(id_box)
	var hero_title := Label.new()
	UITheme.style_label(hero_title, 13, UITheme.GOLD_BRIGHT)
	hero_title.text = "%s  ·  %s" % [hero.definition.display_name, String(hero.profession.id).replace("_", " ").capitalize()]
	id_box.add_child(hero_title)
	var run_meta := Label.new()
	UITheme.style_label(run_meta, 10, UITheme.TEAL)
	run_meta.text = "RUN Lv%d   ·   %d Kills   ·   Abyss %d   ·   Coins %d" % [run.progression.level, run.kills, run.corruption.value, run.coins]
	id_box.add_child(run_meta)

	# Live Stats Strip
	var stats_lbl := Label.new()
	UITheme.style_label(stats_lbl, 10, UITheme.LIGHT)
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.text = "HP %d/%d   ·   ATK %.0f   ·   FREQ %.2f/s   ·   SPD %.0f   ·   REACH %.0f   ·   DEF %.0f" % [
		ceili(hero.health.current), ceili(hero.health.maximum),
		hero.stats.damage, hero.stats.frequency, hero.stats.speed, hero.stats.reach, hero.stats.defense
	]
	right.add_child(stats_lbl)

	# Active Skills Section
	var skills_hdr := Label.new()
	UITheme.style_label(skills_hdr, 10, UITheme.GOLD)
	skills_hdr.text = "ACTIVE SKILLS (%d / %d)" % [run.progression.equipped_skills.size(), RunProgression.MAX_ACTIVE_SKILLS]
	right.add_child(skills_hdr)
	var skills_grid := GridContainer.new()
	skills_grid.columns = 2
	skills_grid.add_theme_constant_override("h_separation", 8)
	skills_grid.add_theme_constant_override("v_separation", 3)
	right.add_child(skills_grid)
	for i in range(RunProgression.MAX_ACTIVE_SKILLS):
		var slot_lbl := Label.new()
		slot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i < run.progression.equipped_skills.size():
			var sid: StringName = run.progression.equipped_skills[i]
			var rank: int = run.progression.skill_rank(sid)
			var def = run.catalog.active_skills.get(sid)
			var sname: String = def.label if def != null else String(sid).replace("_", " ").capitalize()
			var badge: String = "MASTERY" if rank >= 5 else ("R%d" % rank)
			UITheme.style_label(slot_lbl, 10, UITheme.GOLD_BRIGHT if rank >= 5 else UITheme.LIGHT)
			slot_lbl.text = "• %s [%s]" % [sname, badge]
		else:
			UITheme.style_label(slot_lbl, 10, UITheme.MUTED)
			slot_lbl.text = "• Empty skill slot"
		skills_grid.add_child(slot_lbl)

	# Upgrades & Astral Relics Section
	var upgrades_list: PackedStringArray = []
	var keys: Array = run.progression.stacks.keys()
	keys.sort()
	for id_value in keys:
		if run.catalog != null and run.catalog.active_skills.has(id_value): continue
		var count: int = int(run.progression.stacks[id_value])
		if count <= 0: continue
		var udef = run.catalog.upgrades.get(id_value)
		var uname: String = udef.label if udef != null else String(id_value).replace("_", " ").capitalize()
		upgrades_list.append("%s x%d" % [uname, count])
	var upg_lbl := Label.new()
	UITheme.style_label(upg_lbl, 9, UITheme.LIGHT if not upgrades_list.is_empty() else UITheme.MUTED)
	upg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upg_lbl.text = "Upgrades: " + (" · ".join(upgrades_list) if not upgrades_list.is_empty() else "None yet")
	right.add_child(upg_lbl)

	var relic_names: PackedStringArray = []
	if run.astral_wheel != null:
		for hid in run.astral_wheel.relics:
			var entry: Dictionary = run.astral_wheel.relic_entries.get(hid, {})
			var rname: String = String(entry.get("relic_name", String(hid).capitalize()))
			relic_names.append(rname)
	var relic_lbl := Label.new()
	UITheme.style_label(relic_lbl, 9, UITheme.VIOLET if not relic_names.is_empty() else UITheme.MUTED)
	relic_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_lbl.text = "Astral Relics: " + (" · ".join(relic_names) if not relic_names.is_empty() else "None yet")
	right.add_child(relic_lbl)

func _action_btn(parent: Node, text: String, callback: Callable, primary: bool) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size.y = 26
	item.add_theme_font_size_override("font_size", 11)
	if primary: UITheme.apply_primary_button(item)
	item.pressed.connect(func():
		if Time.get_ticks_msec() >= armed_at:
			callback.call())
	parent.add_child(item)
	return item

func focus_primary() -> void:
	if is_instance_valid(resume_button):
		resume_button.grab_focus()

func confirm_abandon() -> void:
	if confirmation.text == "Confirm abandonment": abandon_requested.emit()
	else:
		confirmation.text = "Confirm abandonment"
		armed_at = Time.get_ticks_msec() + 180
