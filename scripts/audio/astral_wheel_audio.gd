extends Node

# Original synthesized audio cues for the Astral Wheel, isolated from the eight combat voices.
# Strictly active-only: paused, unfocused, or post-run triggers are discarded, never replayed.
var run
var player: AudioStreamPlayer
var played: int = 0
static var streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.volume_db = -14
	player.bus = "ChoiceSFX"
	add_child(player)
	if streams.is_empty():
		streams[&"reel_stop"] = _synth([523.25], 0.08, 0.14)
		streams[&"modulating"] = _synth([440.0, 554.37, 659.25], 0.30, 0.22)
		streams[&"number_buff"] = _synth([587.33, 739.99, 880.0], 0.24, 0.18)
		streams[&"limit_break"] = _synth([392.0, 523.25, 659.25, 783.99, 1046.5], 0.56, 0.25)
		streams[&"limit_abyssal"] = _synth([293.66, 349.23, 440.0, 587.33, 698.46], 0.58, 0.28)
		streams[&"relic_pickup"] = _synth([659.25, 880.0, 1174.66], 0.26, 0.18)

static func _synth(notes: Array, duration: float, harmonic: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var sample_count: int = maxi(1, int(duration * stream.mix_rate))
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	var step: float = duration / float(maxi(1, notes.size()))
	for sample in range(sample_count):
		var time: float = float(sample) / float(stream.mix_rate)
		var idx: int = mini(int(time / step), notes.size() - 1)
		var freq: float = float(notes[idx])
		var age: float = fmod(time, step)
		var env: float = minf(age / 0.008, 1.0) * pow(maxf(0.0, 1.0 - age / step), 1.55)
		var wave: float = sin(TAU * freq * time) + harmonic * sin(TAU * freq * 2.0 * time)
		bytes.encode_s16(sample * 2, clampi(int(wave * env * 12500.0), -32767, 32767))
	stream.data = bytes
	return stream

func bind_run(owner) -> void:
	run = owner
	if run.astral_wheel != null:
		run.astral_wheel.reel_locked.connect(_on_reel_locked)
		run.astral_wheel.number_matched.connect(_on_number_matched)
		run.astral_wheel.limit_triggered.connect(_on_limit_triggered)
		run.astral_wheel.relic_collected.connect(_on_relic_collected)
	run.pause.changed.connect(_sync_pause)

func allowed() -> bool:
	if not is_instance_valid(run) or run.phase != "active": return false
	if run.combat_audio != null and not run.combat_audio.enabled: return false
	return not run.pause.is_blocked()

func _play_cue(key: StringName) -> void:
	if not allowed() or not streams.has(key): return
	player.stop()
	player.stream = streams[key]
	player.play()
	played += 1

func _on_reel_locked(_reel_index: int, modulating: bool) -> void:
	_play_cue(&"modulating" if modulating else &"reel_stop")

func _on_number_matched(_code: String, _title: String, _color: Color, _duration: int) -> void:
	_play_cue(&"number_buff")

func _on_limit_triggered(_hero_id: StringName, _title: String, _color: Color, abyssal: bool, _relic_name: String) -> void:
	_play_cue(&"limit_abyssal" if abyssal else &"limit_break")

func _on_relic_collected(_hero_id: StringName, _title: String, _summary: String, _kind: StringName, _color: Color, _pos: Vector2) -> void:
	_play_cue(&"relic_pickup")

func _sync_pause(_state: Dictionary) -> void:
	if not allowed(): player.stop()

func _process(_delta: float) -> void:
	if player.playing and not allowed(): player.stop()

func _exit_tree() -> void:
	player.stop()
	if is_instance_valid(run):
		if run.astral_wheel != null:
			if run.astral_wheel.reel_locked.is_connected(_on_reel_locked): run.astral_wheel.reel_locked.disconnect(_on_reel_locked)
			if run.astral_wheel.number_matched.is_connected(_on_number_matched): run.astral_wheel.number_matched.disconnect(_on_number_matched)
			if run.astral_wheel.limit_triggered.is_connected(_on_limit_triggered): run.astral_wheel.limit_triggered.disconnect(_on_limit_triggered)
			if run.astral_wheel.relic_collected.is_connected(_on_relic_collected): run.astral_wheel.relic_collected.disconnect(_on_relic_collected)
		if run.pause.changed.is_connected(_sync_pause): run.pause.changed.disconnect(_sync_pause)
