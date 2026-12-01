extends Node

# Original synthesized active-only SFX cues for Auto-Cast Skills & Combat Dash.
# Strictly isolated from the 8 combat voices; paused/unfocused/muted triggers are discarded.
var run
var player: AudioStreamPlayer
var played: int = 0
var last_cue_tick: Dictionary = {}
static var streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.volume_db = -15
	player.bus = "ChoiceSFX"
	add_child(player)
	if streams.is_empty():
		streams[&"dash_lunge"] = _synth([260.0, 440.0, 620.0], 0.13, 0.22)
		streams[&"dash_vault"] = _synth([392.0, 587.33, 783.99], 0.14, 0.16)
		streams[&"dash_blink"] = _synth([659.25, 987.77, 523.25], 0.16, 0.25)
		streams[&"storm_chain"] = _synth([880.0, 1174.66, 740.0], 0.12, 0.30)
		streams[&"glacial_ring"] = _synth([783.99, 659.25, 1046.5], 0.18, 0.15)
		streams[&"astral_meteors"] = _synth([523.25, 392.0, 293.66], 0.20, 0.24)
		streams[&"tide_glaive"] = _synth([440.0, 659.25, 554.37], 0.13, 0.18)
		streams[&"cinder_pyre"] = _synth([329.63, 415.30, 493.88], 0.16, 0.26)
		streams[&"runeblade_orbit"] = _synth([587.33, 783.99, 987.77], 0.18, 0.20)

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
		var env: float = minf(age / 0.006, 1.0) * pow(maxf(0.0, 1.0 - age / step), 1.65)
		var wave: float = sin(TAU * freq * time) + harmonic * sin(TAU * freq * 2.0 * time)
		bytes.encode_s16(sample * 2, clampi(int(wave * env * 11500.0), -32767, 32767))
	stream.data = bytes
	return stream

func bind_run(owner) -> void:
	run = owner
	last_cue_tick.clear()
	if run.active_skills != null:
		run.active_skills.skill_triggered.connect(_on_skill_triggered)
	if run.dash != null:
		run.dash.dash_executed.connect(_on_dash_executed)
	run.pause.changed.connect(_sync_pause)

func allowed() -> bool:
	if not is_instance_valid(run) or run.phase != "active": return false
	if run.combat_audio != null and not run.combat_audio.enabled: return false
	return not run.pause.is_blocked()

func _play_cue(key: StringName, tick: int) -> void:
	if not allowed() or not streams.has(key): return
	if tick - int(last_cue_tick.get(key, -100)) < 14: return
	last_cue_tick[key] = tick
	player.stop()
	player.stream = streams[key]
	player.play()
	played += 1

func _on_skill_triggered(skill_id: StringName, _mastery: bool, tick: int) -> void:
	_play_cue(skill_id, tick)

func _on_dash_executed(policy: StringName, _origin: Vector2, _dest: Vector2, tick: int) -> void:
	if policy in [&"phase_blink", &"prism_blink", &"rift_blink"]:
		_play_cue(&"dash_blink", tick)
	elif policy in [&"evasive_vault", &"sniper_vault", &"star_vault"]:
		_play_cue(&"dash_vault", tick)
	else:
		_play_cue(&"dash_lunge", tick)

func _sync_pause(_state: Dictionary) -> void:
	if not allowed(): player.stop()

func _process(_delta: float) -> void:
	if player.playing and not allowed(): player.stop()
