extends "res://scripts/ui/screen.gd"

signal retry_requested
signal new_requested
signal selection_requested

var catalog: ContentCatalog
var summary: Dictionary = {}

func _ready() -> void:
	var victory: bool = String(summary.get("outcome", "defeat")) == "victory"
	var has_rich: bool = summary.has("telemetry") or summary.has("equipped_skills") or summary.has("astral_relics")
	build(596 if has_rich else 560, "ornate" if victory else "alert")
	var compact := panel.get_theme_stylebox("panel").duplicate()
	compact.content_margin_top = 8
	compact.content_margin_bottom = 8
	compact.content_margin_left = 14
	compact.content_margin_right = 14
	panel.add_theme_stylebox_override("panel", compact)
	column.add_theme_constant_override("separation", 4)

	var color = UITheme.GOLD_BRIGHT if victory else UITheme.CORAL
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	column.add_child(header_row)
	var heading := Label.new()
	UITheme.style_title(heading, 24, color)
	heading.text = String(summary.get("outcome", "defeat")).capitalize()
	header_row.add_child(heading)

	var record_badge := _record_badge_text()
	if not record_badge.is_empty():
		var badge_lbl := Label.new()
		UITheme.style_label(badge_lbl, 11, UITheme.GOLD_BRIGHT)
		badge_lbl.text = "  " + record_badge
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		header_row.add_child(badge_lbl)

	if summary.has("rewards") and victory:
		label("CHAPTER 1 / AETHERAN COAST · Completion saved", 10, UITheme.TEAL)

	var prof_str: String = String(summary.get("profession_id", "")).replace("_", " ").capitalize()
	var hero_line: String = "%s%s  ·  Seed %d  ·  %s  ·  RUN Lv%d  ·  %d kills" % [
		String(summary.get("hero_name", "Hero")),
		(" (%s)" % prof_str) if not prof_str.is_empty() else "",
		int(summary.get("seed", 0)),
		String(summary.get("time", "00:00")),
		int(summary.get("level", 1)),
		int(summary.get("kills", 0)),
	]
	label(hero_line, 11, UITheme.LIGHT)

	if has_rich:
		var cols := HBoxContainer.new()
		cols.add_theme_constant_override("separation", 10)
		column.add_child(cols)

		# --- Left: Combat Damage Breakdown ---
		var dmg_panel := PanelContainer.new()
		dmg_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dmg_panel.add_theme_stylebox_override("panel", UITheme.panel_box("surface", 8, 6))
		cols.add_child(dmg_panel)
		var dmg_box := VBoxContainer.new()
		dmg_box.add_theme_constant_override("separation", 3)
		dmg_panel.add_child(dmg_box)
		var telemetry: Dictionary = summary.get("telemetry", {})
		var total_dmg: float = float(telemetry.get("total_damage", 0.0))
		var dmg_hdr := Label.new()
		UITheme.style_label(dmg_hdr, 10, UITheme.GOLD)
		dmg_hdr.text = "DAMAGE BREAKDOWN  ·  TOTAL %s" % _fmt_num(total_dmg)
		dmg_box.add_child(dmg_hdr)
		var ranked := RunTelemetry.ranked_entries(telemetry, catalog)
		if ranked.is_empty():
			var none_lbl := Label.new()
			UITheme.style_label(none_lbl, 10, UITheme.MUTED)
			none_lbl.text = "No enemy damage recorded."
			dmg_box.add_child(none_lbl)
		else:
			var top_dmg: float = maxf(1.0, float(ranked[0].damage))
			for idx in range(mini(5, ranked.size())):
				_add_damage_row(dmg_box, ranked[idx], top_dmg)

		# --- Right: Final Build, Astral & Rewards ---
		var build_panel := PanelContainer.new()
		build_panel.custom_minimum_size.x = 248
		build_panel.add_theme_stylebox_override("panel", UITheme.panel_box("surface", 8, 6))
		cols.add_child(build_panel)
		var build_box := VBoxContainer.new()
		build_box.add_theme_constant_override("separation", 3)
		build_panel.add_child(build_box)
		var build_hdr := Label.new()
		UITheme.style_label(build_hdr, 10, UITheme.TEAL)
		build_hdr.text = "FINAL BUILD & REWARDS"
		build_box.add_child(build_hdr)

		var skill_parts: PackedStringArray = []
		for item in summary.get("equipped_skills", []):
			if item is Dictionary:
				var sid := StringName(item.get("id", ""))
				var rank: int = int(item.get("rank", 1))
				var sname: String = catalog.active_skills[sid].label if (catalog != null and catalog.active_skills.has(sid)) else String(sid).replace("_", " ").capitalize()
				skill_parts.append("%s %s" % [sname, "M" if rank >= 5 else ("R%d" % rank)])
		_mini_line(build_box, "Skills: " + (" · ".join(skill_parts) if not skill_parts.is_empty() else "Base weapon only"), UITheme.LIGHT)

		var relics: Array = summary.get("astral_relics", [])
		var astral_text := "Abyss %d  ·  Spins %d  ·  Limits %d  ·  Relics %d" % [
			int(summary.get("corruption", 0)),
			int(summary.get("astral_spins", 0)),
			int(summary.get("astral_limits", 0)),
			relics.size(),
		]
		_mini_line(build_box, astral_text, UITheme.VIOLET)

		if summary.has("rewards"):
			var reward_txt := "Saved: +%d tickets%s" % [int(summary.rewards.get("tickets", 0)), " · Sera recruited!" if summary.rewards.get("sera", false) else ""]
			_mini_line(build_box, reward_txt, UITheme.GOLD)
		label("RUN level, upgrades and branches reset next expedition.", 9, UITheme.MUTED)
	else:
		if summary.has("rewards"):
			label("Saved: +%d recruitment tickets%s" % [summary.rewards.get("tickets", 0), " · Sera recruited!" if summary.rewards.get("sera", false) else ""], 11, UITheme.GOLD)
		label("RUN level, upgrades and branches reset next expedition.", 9, UITheme.MUTED)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	column.add_child(actions)
	var retry_btn := _footer_btn(actions, "Retry  /  same hero and seed", func(): retry_requested.emit(), true)
	retry_btn.grab_focus()
	_footer_btn(actions, "New Expedition  /  new seed", func(): new_requested.emit(), false)
	_footer_btn(actions, "Return to guild", func(): selection_requested.emit(), false)

func _record_badge_text() -> String:
	var flags = summary.get("record_flags", {})
	if not (flags is Dictionary): return ""
	if bool(flags.get("new_best_time", false)): return "★ NEW BEST TIME"
	if bool(flags.get("first_hero_clear", false)): return "★ FIRST HERO CLEAR"
	if bool(flags.get("new_best_kills", false)): return "★ NEW KILL RECORD"
	return ""

func _add_damage_row(parent: Node, entry: Dictionary, max_damage: float) -> void:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 1)
	parent.add_child(wrap)
	var top := HBoxContainer.new()
	wrap.add_child(top)
	var name_lbl := Label.new()
	UITheme.style_label(name_lbl, 9, UITheme.LIGHT)
	name_lbl.text = String(entry.label)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_lbl)
	var val_lbl := Label.new()
	UITheme.style_label(val_lbl, 9, entry.color)
	val_lbl.text = "%s (%d%%)" % [_fmt_num(float(entry.damage)), roundi(float(entry.share) * 100.0)]
	top.add_child(val_lbl)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color("0a131c")
	bar_bg.custom_minimum_size = Vector2(0, 5)
	wrap.add_child(bar_bg)
	var fill := ColorRect.new()
	fill.color = entry.color
	var frac: float = clampf(float(entry.damage) / max_damage, 0.04, 1.0)
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_right = frac
	fill.anchor_bottom = 1.0
	fill.offset_left = 1
	fill.offset_top = 1
	fill.offset_right = -1
	fill.offset_bottom = -1
	bar_bg.add_child(fill)

func _mini_line(parent: Node, text: String, tint: Color) -> void:
	var lbl := Label.new()
	UITheme.style_label(lbl, 9, tint)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = text
	parent.add_child(lbl)

func _footer_btn(parent: Node, text: String, callback: Callable, primary: bool) -> Button:
	var item := Button.new()
	item.text = text
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.custom_minimum_size.y = 26
	item.add_theme_font_size_override("font_size", 10)
	if primary: UITheme.apply_primary_button(item)
	item.pressed.connect(func():
		if Time.get_ticks_msec() >= armed_at:
			callback.call())
	parent.add_child(item)
	return item

static func _fmt_num(value: float) -> String:
	var n: int = roundi(value)
	if n >= 10000: return "%.1fk" % (float(n) / 1000.0)
	return str(n)
