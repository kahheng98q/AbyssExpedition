class_name AscensionReveal
extends Control

## Fire-Emblem-inspired class ascension transformation theater.
## Strictly presentation-only: reads immutable definitions, never mutates gameplay, RNG, or saves.
## Respects the Visual Comfort Lock: zero full-screen flash, camera shake, or hitstop.

const PixelPresentation = preload("res://scripts/combat/pixel_actor_presentation.gd")

signal finished

const CHARGE_END_USEC: int = 450000
const MORPH_END_USEC: int = 850000
const SHOWCASE_END_USEC: int = 1250000
const TOTAL_USEC: int = 2050000
const SKIP_GUARD_USEC: int = 200000

static var _fanfare_streams: Dictionary = {}

var hero_def: CharacterDefinition
var base_profession: ProfessionDefinition
var promoted_profession: ProfessionDefinition
var run
var host_overlay: Control
var now_usec: Callable = Time.get_ticks_usec

var elapsed_usec: int = 0
var focused: bool = true
var host_occluded: bool = false
var stopped: bool = false
var phase_name: String = "charge"
var fanfare_played: bool = false

var _last_usec: int = -1
var _window: Window
var _audio: AudioStreamPlayer
var _title_font: Font = UITheme.display_font()
var _body_font: Font = UITheme.body_font()
var _body_bold: Font = UITheme.body_bold_font()

func setup(hero: CharacterDefinition, base_prof: ProfessionDefinition, promoted_prof: ProfessionDefinition, expedition = null) -> void:
	hero_def = hero
	base_profession = base_prof
	promoted_profession = promoted_prof
	run = expedition
	elapsed_usec = 0
	phase_name = "charge"
	stopped = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window = get_window()
	focused = DisplayServer.get_name() == "headless" or (_window != null and _window.has_focus())
	if _window != null:
		_window.focus_entered.connect(_on_focus_in)
		_window.focus_exited.connect(_on_focus_out)
	if is_instance_valid(host_overlay):
		host_overlay.visibility_changed.connect(_on_host_overlay_changed)
		host_occluded = host_overlay.visible
	_audio = AudioStreamPlayer.new()
	_audio.volume_db = -14.0
	_audio.bus = "ChoiceSFX"
	_audio.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_audio)
	_ensure_fanfare_streams()
	_try_play_fanfare()
	_last_usec = int(now_usec.call())
	grab_focus()
	queue_redraw()

static func _ensure_fanfare_streams() -> void:
	if not _fanfare_streams.has(&"heroic"):
		_fanfare_streams[&"heroic"] = _synthesize_fanfare(false)
	if not _fanfare_streams.has(&"abyssal"):
		_fanfare_streams[&"abyssal"] = _synthesize_fanfare(true)

static func _synthesize_fanfare(abyssal: bool) -> AudioStreamWAV:
	# Original synthesized mono 22050Hz 16-bit PCM ascension fanfare (~0.92s).
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var duration := 0.92
	# Heroic: bright rising major arpeggio + celebratory fifth chord.
	# Abyssal: resonant dark-fantasy minor/fifth ascension chord.
	var notes: Array = [293.66, 440.0, 523.25, 659.25, 880.0] if abyssal else [523.25, 659.25, 783.99, 1046.50, 1046.50]
	var starts: Array = [0.00, 0.13, 0.26, 0.40, 0.56]
	var lengths: Array = [0.16, 0.16, 0.18, 0.22, 0.36]
	var total_samples: int = int(duration * stream.mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)
	for sample in range(total_samples):
		var t: float = float(sample) / float(stream.mix_rate)
		var mix: float = 0.0
		for i in range(notes.size()):
			var age: float = t - starts[i]
			if age < 0.0 or age > lengths[i]: continue
			var attack: float = minf(age / 0.012, 1.0)
			var decay: float = pow(maxf(0.0, 1.0 - age / lengths[i]), 1.35)
			var env: float = attack * decay
			var freq: float = notes[i]
			var voice: float = sin(TAU * freq * t) + 0.24 * sin(TAU * freq * 2.0 * t)
			if i == notes.size() - 1:
				var harm: float = freq * (0.5 if abyssal else 0.74915)
				voice += 0.35 * sin(TAU * harm * t) + 0.15 * sin(TAU * freq * 1.5 * t)
			mix += voice * env * 0.55
		var clamped: float = clampf(mix, -0.95, 0.95)
		bytes.encode_s16(sample * 2, int(clamped * 13500.0))
	stream.data = bytes
	return stream

func _is_abyssal() -> bool:
	return promoted_profession != null and promoted_profession.id in [&"abyss_swordsman", &"void_caster"]

func _is_celestial() -> bool:
	return promoted_profession != null and promoted_profession.id == &"star_hunter"

func _audio_allowed() -> bool:
	if stopped or host_occluded or not focused: return false
	if is_instance_valid(run):
		if run.phase != "active" or not run.combat_audio.enabled: return false
	return true

func _try_play_fanfare() -> void:
	if fanfare_played or not _audio_allowed() or _audio == null: return
	_audio.stream = _fanfare_streams[&"abyssal" if _is_abyssal() else &"heroic"]
	_audio.play()
	fanfare_played = true

func _on_focus_in() -> void:
	focused = true
	_last_usec = int(now_usec.call())

func _on_focus_out() -> void:
	focused = false
	_last_usec = int(now_usec.call())
	if _audio != null and _audio.playing: _audio.stop()

func _on_host_overlay_changed() -> void:
	set_occluded(is_instance_valid(host_overlay) and host_overlay.visible)

func set_occluded(value: bool) -> void:
	host_occluded = value
	_last_usec = int(now_usec.call())
	if host_occluded and _audio != null and _audio.playing:
		_audio.stop()

func dismiss(force: bool = false) -> bool:
	if stopped: return false
	if not force and elapsed_usec < SKIP_GUARD_USEC: return false
	stop()
	phase_name = "done"
	finished.emit()
	return true

func stop() -> void:
	if stopped: return
	stopped = true
	if _audio != null and _audio.playing: _audio.stop()
	if is_instance_valid(_window):
		if _window.focus_entered.is_connected(_on_focus_in): _window.focus_entered.disconnect(_on_focus_in)
		if _window.focus_exited.is_connected(_on_focus_out): _window.focus_exited.disconnect(_on_focus_out)
	if is_instance_valid(host_overlay) and host_overlay.visibility_changed.is_connected(_on_host_overlay_changed):
		host_overlay.visibility_changed.disconnect(_on_host_overlay_changed)

func _exit_tree() -> void:
	stop()

func _gui_input(event: InputEvent) -> void:
	if host_occluded or stopped: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		dismiss()

func _unhandled_key_input(event: InputEvent) -> void:
	if host_occluded or stopped: return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		dismiss()

func _process(_delta: float) -> void:
	var now: int = int(now_usec.call())
	if stopped or not focused or host_occluded or not is_visible_in_tree():
		_last_usec = now
		if _audio != null and _audio.playing and not _audio_allowed(): _audio.stop()
		return
	if _last_usec < 0:
		_last_usec = now
		return
	var dt: int = maxi(0, now - _last_usec)
	_last_usec = now
	if _audio != null and _audio.playing and not _audio_allowed():
		_audio.stop()
	elapsed_usec += dt
	_update_phase()
	queue_redraw()
	if elapsed_usec >= TOTAL_USEC:
		dismiss(true)

func _update_phase() -> void:
	if elapsed_usec < CHARGE_END_USEC:
		phase_name = "charge"
	elif elapsed_usec < MORPH_END_USEC:
		phase_name = "morph"
	elif elapsed_usec < SHOWCASE_END_USEC:
		phase_name = "showcase"
	elif elapsed_usec < TOTAL_USEC:
		phase_name = "hold"
	else:
		phase_name = "done"

func _accent_colors() -> Dictionary:
	if _is_abyssal():
		return {
			"primary": Color("c49ef5"),
			"bright": Color("ede0ff"),
			"dark": Color("2a1c3f"),
			"border": Color("9b72cf"),
			"panel": "abyss",
		}
	if _is_celestial():
		return {
			"primary": Color("84d8ff"),
			"bright": Color("e6f8ff"),
			"dark": Color("183047"),
			"border": Color("6cb8df"),
			"panel": "ornate",
		}
	return {
		"primary": Color("e9ce95"),
		"bright": Color("fff4d4"),
		"dark": Color("2e271a"),
		"border": Color("c9a966"),
		"panel": "ornate",
	}

func _signature_badge() -> String:
	if promoted_profession == null: return ""
	match promoted_profession.attack_policy:
		&"swordmaster": return "5TH · 360° SPIN"
		&"abyss_swordsman": return "5TH · +2% HEAL"
		&"sharpshooter": return "5TH · 3-VOLLEY"
		&"star_hunter": return "5TH · STAR MARK"
		&"elemental_sage": return "5TH · TWIN BURST"
		&"void_caster": return "5TH · PULL VORTEX"
	return "PROMOTED"

func _draw() -> void:
	if hero_def == null or promoted_profession == null: return
	var theme_cols := _accent_colors()
	var primary: Color = theme_cols.primary
	var bright: Color = theme_cols.bright
	var border: Color = theme_cols.border

	# Localized dim scrim (no white/red full-screen flash).
	var scrim_alpha: float = 0.74 * clampf(elapsed_usec / 120000.0, 0.35, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.024, 0.04, 0.065, scrim_alpha))

	# Ceremonial theater card centered cleanly in 640x360 while leaving the top-right DEV corner unobstructed.
	var card_size := Vector2(400, 268)
	var card_pos := ((size - card_size) * 0.5).floor()
	card_pos.y = maxf(34.0, card_pos.y)
	var card_rect := Rect2(card_pos, card_size)

	# Outer shadow + UITheme pixel-art panel frame.
	draw_rect(Rect2(card_pos + Vector2(3, 4), card_size), Color(0.01, 0.015, 0.025, 0.85))
	var panel_box: StyleBoxTexture = UITheme.panel_box(theme_cols.panel, 0, 0)
	panel_box.draw(get_canvas_item(), card_rect)
	draw_rect(Rect2(card_pos + Vector2(3, 3), Vector2(card_size.x - 6, 2)), primary)
	draw_rect(Rect2(card_pos + Vector2(3, card_size.y - 5), Vector2(card_size.x - 6, 2)), border.darkened(0.25))

	var swapped: bool = elapsed_usec >= 650000
	var revealed: bool = elapsed_usec >= MORPH_END_USEC
	var branch_label := String(promoted_profession.id).replace("_", " ").to_upper()
	var header_text := ("ASCENDED · " + branch_label) if revealed else ("CLASS ASCENSION · " + hero_def.display_name.to_upper())
	var header_col := bright if revealed else primary
	var header_w: float = _title_font.get_string_size(header_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var header_pos := Vector2(floorf(card_pos.x + (card_size.x - header_w) * 0.5), card_pos.y + 26.0)
	draw_string_outline(_title_font, header_pos, header_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 3, Color("070d14"))
	draw_string(_title_font, header_pos, header_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, header_col)

	var sub_text := ProgressionStyle.branch_role(promoted_profession) if revealed else (hero_def.display_name + "  ·  " + String(base_profession.id).capitalize() + "  >  " + branch_label.capitalize())
	var sub_w: float = _body_font.get_string_size(sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var sub_pos := Vector2(floorf(card_pos.x + (card_size.x - sub_w) * 0.5), card_pos.y + 42.0)
	draw_string(_body_font, sub_pos, sub_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, primary if revealed else UITheme.MUTED)

	# Left/center transformation stage (236x184) + right portrait & stats panel (128x184).
	var stage_rect := Rect2(card_pos + Vector2(14, 52), Vector2(236, 184))
	var info_rect := Rect2(card_pos + Vector2(258, 52), Vector2(128, 184))
	_draw_stage(stage_rect, swapped, revealed, primary, bright, border)
	_draw_info_panel(info_rect, swapped, revealed, primary, bright, border)

	# Bottom progress bar & skip prompt.
	var footer_y: float = card_pos.y + card_size.y - 24.0
	var bar_w: float = card_size.x - 28.0
	var progress: float = clampf(float(elapsed_usec) / float(TOTAL_USEC), 0.0, 1.0)
	draw_rect(Rect2(card_pos.x + 14.0, footer_y, bar_w, 3), Color("162430"))
	draw_rect(Rect2(card_pos.x + 14.0, footer_y, floorf(bar_w * progress), 3), primary)

	var hint := "Click / Enter / Space to continue" if elapsed_usec >= SKIP_GUARD_USEC else "Ascending..."
	var hint_col := bright if phase_name == "hold" else UITheme.MUTED
	var hint_w: float = _body_font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(_body_font, Vector2(floorf(card_pos.x + (card_size.x - hint_w) * 0.5), footer_y + 16.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hint_col)

func _draw_stage(stage_rect: Rect2, swapped: bool, revealed: bool, primary: Color, bright: Color, border: Color) -> void:
	draw_rect(stage_rect, Color("09121a"))
	draw_rect(stage_rect, border.darkened(0.35), false, 1)

	var stage_cx: float = floorf(stage_rect.position.x + stage_rect.size.x * 0.5)
	var ground_y: float = stage_rect.end.y - 16.0

	# Altar pedestal & subtle runic floor circle (strictly inside stage_rect).
	draw_rect(Rect2(stage_rect.position.x + 2, ground_y, stage_rect.size.x - 4, stage_rect.end.y - ground_y - 1), Color("12202c"))
	draw_line(Vector2(stage_rect.position.x + 6, ground_y), Vector2(stage_rect.end.x - 6, ground_y), Color("28404d"), 1)
	draw_set_transform(Vector2(stage_cx, ground_y + 2.0), 0, Vector2(1.0, 0.34))
	draw_arc(Vector2.ZERO, 48.0, 0, TAU, 28, Color(primary, 0.55 if revealed else 0.32), 2.0)
	draw_arc(Vector2.ZERO, 32.0, 0, TAU, 20, Color(bright, 0.35), 1.0)
	draw_set_transform(Vector2.ZERO)

	# Localized charge light threads & rising pixel motes (Phase 1 & 2).
	var local_tick: int = int(elapsed_usec / 16667)
	if elapsed_usec < MORPH_END_USEC:
		var charge_t: float = clampf(float(elapsed_usec) / float(MORPH_END_USEC), 0.0, 1.0)
		var pillar_w: float = 12.0 + charge_t * 28.0
		draw_rect(Rect2(floorf(stage_cx - pillar_w * 0.5), stage_rect.position.y + 4, floorf(pillar_w), ground_y - stage_rect.position.y - 4), Color(primary, 0.14 + charge_t * 0.16))
		for i in range(12):
			var spread: float = [-58.0, 52.0, -42.0, 40.0, -28.0, 30.0, -18.0, 18.0, -50.0, 48.0, -10.0, 12.0][i]
			var speed: float = 0.65 + (i % 4) * 0.22
			var mote_t: float = fmod(charge_t * speed + i * 0.11, 1.0)
			var mx: float = floorf(stage_cx + spread * (1.0 - mote_t * 0.35))
			var my: float = floorf(lerpf(ground_y - 4.0, stage_rect.position.y + 12.0, mote_t))
			var mcol: Color = bright if (i % 2 == 0) else primary
			mcol.a = sin(PI * mote_t) * 0.9
			draw_rect(Rect2(mx, my, 2, 4), mcol)

	# Draw Hero Sprite (Base before 0.65s, Promoted at/after 0.65s) at crisp integer zoom.
	var visual: VisualSet = hero_def.visual_set
	if visual != null and visual.sprite_sheet != null:
		var cell: Vector2i = visual.sprite_cell_size
		var zoom: int = 2 if cell.y <= 96 else 1
		var sheet: Texture2D = PixelPresentation.sheet_for(visual, promoted_profession.id) if swapped else visual.sprite_sheet
		var col: int = 0
		if phase_name == "showcase":
			var sc_t: float = clampf(float(elapsed_usec - MORPH_END_USEC) / float(SHOWCASE_END_USEC - MORPH_END_USEC), 0.0, 1.0)
			col = 10 + clampi(int(sc_t * 4.0), 0, 3) # 4-frame attack showcase pose
		elif phase_name == "hold":
			col = (local_tick / 10) % 4
		var draw_size := Vector2(cell * zoom)
		# Align ground baseline (bottom opaque row y = cell.y - 2) squarely onto altar ground_y.
		# Only clamp if visible head (accounting for sprite_top_padding) would exceed stage top.
		var dst_pos := Vector2(floorf(stage_cx - draw_size.x * 0.5), floorf(ground_y - draw_size.y + 2 * zoom))
		var visible_top: float = dst_pos.y + visual.sprite_top_padding * zoom
		if visible_top < stage_rect.position.y + 4.0:
			dst_pos.y += (stage_rect.position.y + 4.0) - visible_top
		var tint := Color.WHITE
		if phase_name == "morph":
			var mt: float = clampf(float(elapsed_usec - CHARGE_END_USEC) / float(MORPH_END_USEC - CHARGE_END_USEC), 0.0, 1.0)
			var glow: float = sin(PI * mt)
			tint = Color(1.0 + glow * 0.75, 1.0 + glow * 0.75, 1.0 + glow * 0.75, 1.0)
		draw_texture_rect_region(sheet, Rect2(dst_pos, draw_size), Rect2(Vector2(col * cell.x, 0), Vector2(cell)), tint)
		if revealed:
			var sig_anchor := Vector2(stage_cx, ground_y - 14.0)
			var sig_rect := Rect2(dst_pos - sig_anchor, draw_size)
			PixelPresentation.draw_branch_signature(self, promoted_profession.id, local_tick, sig_rect, visual.sprite_top_padding * zoom, sig_anchor)

	# Localized Transformation Pillar & Radiating Pixel Diamonds (Phase 2: 0.45s -> 0.85s).
	if phase_name == "morph":
		var mt: float = clampf(float(elapsed_usec - CHARGE_END_USEC) / float(MORPH_END_USEC - CHARGE_END_USEC), 0.0, 1.0)
		var peak: float = sin(PI * mt)
		var outer_w: float = floorf(28.0 + peak * 54.0)
		var inner_w: float = floorf(8.0 + peak * 24.0)
		var top_y: float = stage_rect.position.y + 3.0
		var col_h: float = ground_y - top_y
		draw_rect(Rect2(floorf(stage_cx - outer_w * 0.5), top_y, outer_w, col_h), Color(primary, peak * 0.42))
		draw_rect(Rect2(floorf(stage_cx - inner_w * 0.5), top_y, inner_w, col_h), Color(bright, peak * 0.65))
		var burst_center := Vector2(stage_cx, ground_y - 64.0)
		if mt >= 0.45:
			var bt: float = clampf((mt - 0.45) / 0.55, 0.0, 1.0)
			var rad: float = 18.0 + bt * 68.0
			draw_arc(burst_center, rad, 0, TAU, 24, Color(bright, (1.0 - bt) * 0.85), 2.0)
			draw_arc(burst_center, rad * 0.65, 0, TAU, 20, Color(primary, (1.0 - bt) * 0.7), 1.0)
			for i in range(8):
				var ang: float = i * TAU / 8.0 + 0.25
				var at := (burst_center + Vector2(cos(ang), sin(ang)) * rad).round()
				if stage_rect.grow(-4.0).has_point(at):
					PixelPresentation._draw_pixel_diamond(self, at, 2, bright if i % 2 == 0 else primary, Color("070d14"))

func _draw_info_panel(info_rect: Rect2, swapped: bool, revealed: bool, primary: Color, bright: Color, border: Color) -> void:
	draw_rect(info_rect, Color("0e1a24"))
	draw_rect(info_rect, border.darkened(0.35), false, 1)

	# Promoted 32x32 Portrait rendered at crisp integer 2x (64x64) inside ornate brass/violet frame.
	var frame_size := Vector2(68, 68)
	var frame_pos := Vector2(floorf(info_rect.position.x + (info_rect.size.x - frame_size.x) * 0.5), info_rect.position.y + 10.0)
	draw_rect(Rect2(frame_pos, frame_size), Color("070d14"))
	draw_rect(Rect2(frame_pos + Vector2(1, 1), frame_size - Vector2(2, 2)), primary if swapped else Color("34515c"), false, 1)
	var portrait: Texture2D = PixelPresentation.portrait_for(hero_def, promoted_profession.id) if swapped else hero_def.portrait
	if portrait != null:
		var psize: Vector2 = portrait.get_size()
		var factor: float = maxf(1.0, floorf(minf(64.0 / psize.x, 64.0 / psize.y)))
		var draw_p := psize * factor
		var ppos := (frame_pos + (frame_size - draw_p) * 0.5).floor()
		draw_texture_rect(portrait, Rect2(ppos, draw_p), false, Color.WHITE)

	var x0: float = info_rect.position.x + 10.0
	var y: float = frame_pos.y + frame_size.y + 16.0
	var tag := _signature_badge()
	draw_rect(Rect2(x0 - 2.0, y - 11.0, info_rect.size.x - 16.0, 15.0), Color(primary, 0.16 if revealed else 0.08))
	draw_rect(Rect2(x0 - 2.0, y - 11.0, info_rect.size.x - 16.0, 15.0), Color(primary, 0.5), false, 1)
	var tag_w: float = _body_bold.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(_body_bold, Vector2(floorf(info_rect.position.x + (info_rect.size.x - tag_w) * 0.5), y), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, bright if revealed else primary)

	y += 18.0
	var bs: StatBlock = CharacterFactory.progression_stats(hero_def, base_profession, 1)
	var ps: StatBlock = CharacterFactory.progression_stats(hero_def, promoted_profession, 1)
	var rows: Array[Array] = [
		["HP", _stat_delta(bs.max_health, ps.max_health)],
		["DMG", _stat_delta(bs.damage, ps.damage)],
		["RCH", _stat_delta(bs.reach, ps.reach)],
	]
	for row in rows:
		draw_string(_body_font, Vector2(x0, y), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
		var val_w: float = _body_bold.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(_body_bold, Vector2(info_rect.end.x - 10.0 - val_w, y), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("dfebe7"))
		y += 16.0

	y += 4.0
	var passive_text := "PASSIVE · " + String(hero_def.passive.id).replace("_", " ").capitalize()
	draw_string(_body_font, Vector2(x0, y), passive_text, HORIZONTAL_ALIGNMENT_LEFT, info_rect.size.x - 20.0, 10, Color("a9e8d2"))

static func _stat_delta(before: float, after: float) -> String:
	if is_equal_approx(before, after): return "%.0f" % after
	return "%.0f > %.0f" % [before, after]
