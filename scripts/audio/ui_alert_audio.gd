extends Node

# Active-only synthesized alert cues (corruption threshold, boss arrival, dash ready).
# Isolated from the 8 combat voices; paused/unfocused/muted triggers are discarded.
var run
var player: AudioStreamPlayer
var played: int = 0
var last_tier: int = 0
var boss_announced: bool = false
var dash_was_cooling: bool = false
var last_dash_ready_tick: int = -200
static var streams: Dictionary = {}

func _ready() -> void:
	name = "UIAlertAudio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.volume_db = -15.0
	player.bus = "ChoiceSFX"
	add_child(player)
	if streams.is_empty():
		streams[&"corruption_tier"] = _synth([293.66, 277.18, 220.0, 329.63], 0.36, 0.28)
		streams[&"boss_arrival"] = _synth([146.83, 220.0, 138.59, 146.83], 0.52, 0.35)
		streams[&"dash_ready"] = _synth([880.0, 1174.66], 0.08, 0.10)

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
		var env: float = minf(age / 0.008, 1.0) * pow(maxf(0.0, 1.0 - age / step), 1.6)
		var wave: float = sin(TAU * freq * time) + harmonic * sin(TAU * freq * 2.0 * time)
		bytes.encode_s16(sample * 2, clampi(int(wave * env * 11000.0), -32767, 32767))
	stream.data = bytes
	return stream

func bind_run(owner) -> void:
	run = owner
	last_tier = _tier_for(run.corruption.value)
	boss_announced = run.boss_actor != null
	dash_was_cooling = false
	last_dash_ready_tick = -200
	run.state_changed.connect(_on_state_changed)
	run.pause.changed.connect(_sync_pause)

static func _tier_for(value: int) -> int:
	if value >= 100: return 100
	if value >= 75: return 75
	if value >= 50: return 50
	if value >= 25: return 25
	return 0

func allowed() -> bool:
	if not is_instance_valid(run) or run.phase != "active": return false
	if run.combat_audio != null and not run.combat_audio.enabled: return false
	return not run.pause.is_blocked()

func _play_cue(key: StringName, volume_offset_db: float = 0.0) -> void:
	if not allowed() or not streams.has(key): return
	player.stop()
	player.stream = streams[key]
	player.volume_db = -15.0 + volume_offset_db
	player.play()
	played += 1

func _on_state_changed() -> void:
	if not is_instance_valid(run) or run.phase != "active": return
	var tick: int = run.clock.tick
	if not boss_announced and run.boss_actor != null:
		boss_announced = true
		_play_cue(&"boss_arrival", 2.0)
	var tier: int = _tier_for(run.corruption.value)
	if tier > last_tier:
		last_tier = tier
		_play_cue(&"corruption_tier", 0.0)
	if run.dash != null:
		var cooling: bool = run.dash.cooldown_fraction(tick) > 0.0
		if dash_was_cooling and not cooling and run.dash.total_dashes > 0 and tick - last_dash_ready_tick >= 45:
			last_dash_ready_tick = tick
			_play_cue(&"dash_ready", -6.0)
		dash_was_cooling = cooling

func _sync_pause(_state: Dictionary) -> void:
	if not allowed(): player.stop()

func _process(_delta: float) -> void:
	if player.playing and not allowed(): player.stop()

func _exit_tree() -> void:
	if is_instance_valid(player): player.stop()
	if is_instance_valid(run):
		if run.state_changed.is_connected(_on_state_changed): run.state_changed.disconnect(_on_state_changed)
		if run.pause.changed.is_connected(_sync_pause): run.pause.changed.disconnect(_sync_pause)
