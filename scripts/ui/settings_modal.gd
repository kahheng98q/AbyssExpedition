class_name SettingsModal
extends "res://scripts/ui/screen.gd"

signal closed
signal settings_changed

var value_labels: Dictionary = {}
var toggle_buttons: Dictionary = {}
var display_button: Button
var mute_button: Button
var close_button: Button
var preview_player: AudioStreamPlayer
static var preview_stream: AudioStreamWAV

func _ready() -> void:
	name = "SettingsModal"
	process_mode = Node.PROCESS_MODE_ALWAYS
	build(540, "ornate")
	var compact := panel.get_theme_stylebox("panel").duplicate()
	compact.content_margin_top = 10
	compact.content_margin_bottom = 10
	compact.content_margin_left = 14
	compact.content_margin_right = 14
	panel.add_theme_stylebox_override("panel", compact)
	column.add_theme_constant_override("separation", 6)

	preview_player = AudioStreamPlayer.new()
	preview_player.bus = "ChoiceSFX"
	preview_player.volume_db = -14.0
	preview_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(preview_player)
	if preview_stream == null:
		preview_stream = _make_preview_ping()

	title("Settings", 22, UITheme.GOLD_BRIGHT, true)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	column.add_child(columns)

	# --- Left Column: Audio & Display ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 5)
	columns.add_child(left)
	_section_header(left, "AUDIO & DISPLAY")
	_volume_row(left, "Master Volume", "master_volume", true)
	_volume_row(left, "Music (BGM)", "music_volume", false)
	_volume_row(left, "Sound Effects", "sfx_volume", true)

	var mute_row := HBoxContainer.new()
	mute_row.add_theme_constant_override("separation", 6)
	left.add_child(mute_row)
	_row_label(mute_row, "Mute All Audio")
	mute_button = _small_button("", func(): _toggle_bool("muted"))
	mute_button.custom_minimum_size.x = 92
	mute_row.add_child(mute_button)

	var disp_row := HBoxContainer.new()
	disp_row.add_theme_constant_override("separation", 6)
	left.add_child(disp_row)
	_row_label(disp_row, "Display Scale")
	display_button = _small_button("", _cycle_display)
	display_button.custom_minimum_size.x = 114
	disp_row.add_child(display_button)

	# --- Right Column: Combat HUD & Readability ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	columns.add_child(right)
	_section_header(right, "COMBAT HUD & CUES")
	_toggle_row(right, "Damage Numbers", "show_damage_numbers")
	_toggle_row(right, "Off-Screen Pointers", "show_offscreen_pointers")
	_toggle_row(right, "Milestone Banners", "show_milestone_banners")
	_toggle_row(right, "Hero Dash Indicator", "show_dash_indicator")
	var hint := Label.new()
	UITheme.style_label(hint, 9, UITheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "Saved locally to settings.json.\nZero impact on save profile or RNG."
	right.add_child(hint)

	UITheme.ornate_divider(column)
	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 8)
	column.add_child(footer_row)
	var reset_btn := Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.custom_minimum_size = Vector2(124, 26)
	reset_btn.pressed.connect(_reset_all)
	footer_row.add_child(reset_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_row.add_child(spacer)
	close_button = Button.new()
	close_button.text = "Close  /  Esc"
	close_button.custom_minimum_size = Vector2(120, 26)
	UITheme.apply_primary_button(close_button)
	close_button.pressed.connect(func(): _request_close())
	footer_row.add_child(close_button)
	close_button.grab_focus()
	refresh()

func _section_header(parent: Node, text: String) -> void:
	var lbl := Label.new()
	UITheme.style_label(lbl, 10, UITheme.TEAL)
	lbl.text = text
	parent.add_child(lbl)

func _row_label(parent: Node, text: String) -> Label:
	var lbl := Label.new()
	UITheme.style_label(lbl, 11, UITheme.LIGHT)
	lbl.text = text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(lbl)
	return lbl

func _small_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(24, 22)
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(func():
		if Time.get_ticks_msec() >= armed_at:
			callback.call())
	return b

func _volume_row(parent: Node, title_text: String, key: String, play_ping: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	_row_label(row, title_text)
	var minus := _small_button("-", func(): _step_volume(key, -0.1, play_ping))
	minus.name = key + "_minus"
	row.add_child(minus)
	var val := Label.new()
	UITheme.style_label(val, 11, UITheme.GOLD)
	val.custom_minimum_size.x = 38
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	value_labels[key] = val
	var plus := _small_button("+", func(): _step_volume(key, 0.1, play_ping))
	plus.name = key + "_plus"
	row.add_child(plus)

func _toggle_row(parent: Node, title_text: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	_row_label(row, title_text)
	var btn := _small_button("", func(): _toggle_bool(key))
	btn.name = key + "_toggle"
	btn.custom_minimum_size.x = 64
	row.add_child(btn)
	toggle_buttons[key] = btn

func _step_volume(key: String, delta: float, play_ping: bool) -> void:
	var next: float = clampf(roundf((UserSettings.volume(key) + delta) * 10.0) / 10.0, 0.0, 1.0)
	UserSettings.set_value(key, next)
	UserSettings.apply_audio()
	refresh()
	settings_changed.emit()
	if play_ping and not UserSettings.flag("muted", false) and DisplayServer.get_name() != "headless":
		preview_player.stop()
		preview_player.stream = preview_stream
		preview_player.play()

func _toggle_bool(key: String) -> void:
	UserSettings.set_value(key, not UserSettings.flag(key, false))
	UserSettings.apply_audio()
	refresh()
	settings_changed.emit()

func _cycle_display() -> void:
	var cur: String = String(UserSettings.current().get("display_mode", "windowed_2x"))
	var idx: int = UserSettings.DISPLAY_MODES.find(cur)
	var next_mode: String = UserSettings.DISPLAY_MODES[(idx + 1) % UserSettings.DISPLAY_MODES.size()]
	UserSettings.set_value("display_mode", next_mode)
	UserSettings.apply_display(get_window())
	refresh()
	settings_changed.emit()

func _reset_all() -> void:
	if Time.get_ticks_msec() < armed_at: return
	UserSettings.reset_defaults()
	UserSettings.apply_audio()
	UserSettings.apply_display(get_window())
	refresh()
	settings_changed.emit()

func refresh() -> void:
	var s: Dictionary = UserSettings.current()
	for key in value_labels:
		value_labels[key].text = "%d%%" % roundi(float(s.get(key, 1.0)) * 100.0)
	if is_instance_valid(mute_button):
		mute_button.text = "MUTED" if bool(s.get("muted", false)) else "ACTIVE"
	if is_instance_valid(display_button):
		var mode: String = String(s.get("display_mode", "windowed_2x"))
		display_button.text = String(UserSettings.DISPLAY_LABELS.get(mode, mode))
	for key in toggle_buttons:
		toggle_buttons[key].text = "ON" if bool(s.get(key, true)) else "OFF"

func _request_close() -> void:
	if Time.get_ticks_msec() < armed_at: return
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() >= armed_at:
			closed.emit()

static func _make_preview_ping() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var count: int = int(0.09 * 22050)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / 22050.0
		var env: float = minf(t / 0.005, 1.0) * pow(maxf(0.0, 1.0 - t / 0.09), 1.8)
		var wave: float = sin(TAU * 659.25 * t) + 0.18 * sin(TAU * 1318.5 * t)
		bytes.encode_s16(i * 2, clampi(int(wave * env * 11000.0), -32767, 32767))
	stream.data = bytes
	return stream
