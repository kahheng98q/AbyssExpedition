class_name MusicDirector
extends Node

const MIX_RATE := 16000
const BASE_DB := -11.0
const DUCK_DB := -19.0

static var _tracks: Dictionary = {}

var player: AudioStreamPlayer
var mode: StringName = &""
var ducked: bool = false
var focused: bool = true

func _ready() -> void:
	name = "MusicDirector"
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.name = "MusicVoice"
	player.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	player.volume_db = BASE_DB
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)

static func build_track(track_id: StringName) -> AudioStreamWAV:
	if _tracks.has(track_id):
		return _tracks[track_id]
	var stream: AudioStreamWAV
	match track_id:
		&"expedition":
			# Driving dark-fantasy coastal pulse in D Dorian (16 steps, 0.30s/step = 4.8s seamless loop).
			var melody := [293.66, 349.23, 440.0, 392.0, 329.63, 349.23, 293.66, 261.63,
				293.66, 440.0, 523.25, 440.0, 392.0, 349.23, 329.63, 293.66]
			var bass := [73.42, 73.42, 73.42, 73.42, 65.41, 65.41, 65.41, 65.41,
				87.31, 87.31, 87.31, 87.31, 82.41, 82.41, 73.42, 73.42]
			stream = _synth_loop(melody, bass, 0.30, 0.24, 0.16, 0.42)
		&"boss":
			# Urgent minor-key Hierophant ostinato (16 steps, 0.24s/step = 3.84s seamless loop).
			var melody := [293.66, 311.13, 440.0, 311.13, 293.66, 261.63, 293.66, 349.23,
				440.0, 466.16, 587.33, 466.16, 440.0, 392.0, 349.23, 311.13]
			var bass := [73.42, 73.42, 77.78, 77.78, 73.42, 73.42, 65.41, 65.41,
				73.42, 73.42, 87.31, 87.31, 82.41, 82.41, 77.78, 73.42]
			stream = _synth_loop(melody, bass, 0.24, 0.30, 0.22, 0.50)
		_:
			# Calm brooding Guild coastal harp & drone in D Dorian (16 steps, 0.36s/step = 5.76s loop).
			var melody := [293.66, 329.63, 349.23, 440.0, 392.0, 349.23, 329.63, 261.63,
				293.66, 349.23, 440.0, 523.25, 440.0, 392.0, 329.63, 293.66]
			var bass := [73.42, 73.42, 73.42, 73.42, 82.41, 82.41, 65.41, 65.41,
				87.31, 87.31, 87.31, 87.31, 82.41, 82.41, 73.42, 73.42]
			stream = _synth_loop(melody, bass, 0.36, 0.16, 0.08, 0.34)
	_tracks[track_id] = stream
	return stream

static func _synth_loop(melody: Array, bass: Array, step_sec: float, harmonic2: float, harmonic3: float, bass_mix: float) -> AudioStreamWAV:
	var steps: int = maxi(1, melody.size())
	var step_samples: int = maxi(1, int(round(step_sec * float(MIX_RATE))))
	var total_samples: int = steps * step_samples
	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var inv_step: float = 1.0 / float(step_samples)
	var fade_samples: int = mini(240, step_samples / 4)
	for i in range(total_samples):
		var step_idx: int = i / step_samples
		var local_i: int = i - step_idx * step_samples
		var frac: float = float(local_i) * inv_step
		var t: float = float(i) * inv_rate
		var mf: float = float(melody[step_idx])
		var bf: float = float(bass[step_idx % bass.size()])
		# Soft plucked dark-fantasy harp/organ envelope.
		var attack: float = minf(frac / 0.06, 1.0)
		var decay: float = pow(maxf(0.0, 1.0 - frac), 1.35)
		var env: float = attack * (0.28 + 0.72 * decay)
		var lead: float = sin(TAU * mf * t) + harmonic2 * sin(TAU * mf * 2.0 * t) + harmonic3 * sin(TAU * mf * 3.0 * t)
		# Warm sustained bass drone with subtle fifth shimmer.
		var bass_env: float = 0.65 + 0.35 * pow(maxf(0.0, 1.0 - frac), 0.75)
		var low: float = sin(TAU * bf * t) + 0.30 * sin(TAU * bf * 1.5 * t)
		var sample_val: float = lead * env * 0.42 + low * bass_env * bass_mix * 0.45
		# Seamless loop edge fade to eliminate clicks at wrap-around.
		if i < fade_samples:
			sample_val *= float(i) / float(fade_samples)
		elif i >= total_samples - fade_samples:
			sample_val *= float(total_samples - 1 - i) / float(fade_samples)
		bytes.encode_s16(i * 2, clampi(int(sample_val * 14000.0), -32767, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total_samples
	stream.data = bytes
	return stream

func set_mode(next_mode: StringName) -> void:
	if next_mode == mode:
		_sync_playback()
		return
	mode = next_mode
	if mode == &"" or DisplayServer.get_name() == "headless":
		if is_instance_valid(player): player.stop()
		return
	if is_instance_valid(player):
		player.stream = build_track(mode)
		_sync_playback()

func set_ducked(value: bool) -> void:
	ducked = value
	if is_instance_valid(player):
		player.volume_db = DUCK_DB if ducked else BASE_DB

func set_focused(value: bool) -> void:
	focused = value
	_sync_playback()

func _sync_playback() -> void:
	if not is_instance_valid(player): return
	player.volume_db = DUCK_DB if ducked else BASE_DB
	if DisplayServer.get_name() == "headless" or mode == &"":
		player.stop()
		return
	var should_play: bool = focused and not UserSettings.flag("muted", false) and UserSettings.volume("music_volume", 0.70) > 0.001
	if not should_play:
		if player.playing:
			player.stream_paused = true
		return
	if player.stream == null:
		player.stream = build_track(mode)
	if player.stream_paused:
		player.stream_paused = false
	elif not player.playing:
		player.play()

func shutdown() -> void:
	mode = &""
	if is_instance_valid(player):
		player.stop()
		player.stream_paused = false
		player.stream = null

func _exit_tree() -> void:
	shutdown()
