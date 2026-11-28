extends Node

# Original synthesized one-voice reward cue, isolated from the eight combat voices.
# No queued successes: overlay/focus suppression discards the sound, never replays it.
var run
var player: AudioStreamPlayer
var played: int = 0
static var streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.volume_db = -15
	player.bus = "ChoiceSFX"
	add_child(player)
	for kind in [&"upgrade", &"promotion"]:
		if not streams.has(kind): streams[kind] = synthesize(kind == &"promotion")

static func synthesize(major: bool) -> AudioStreamWAV:
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var duration = 0.54 if major else 0.22
	var notes = [392.0, 493.88, 587.33, 783.99] if major else [659.25, 987.77]
	var bytes = PackedByteArray()
	bytes.resize(int(duration * stream.mix_rate) * 2)
	for sample in bytes.size() / 2:
		var time = float(sample) / stream.mix_rate
		var step = duration / notes.size()
		var note = mini(int(time / step), notes.size() - 1)
		var age = fmod(time, step)
		var envelope = minf(age / 0.008, 1.0) * pow(1.0 - age / step, 1.6)
		var wave = sin(TAU * notes[note] * time) + 0.18 * sin(TAU * notes[note] * 2 * time)
		bytes.encode_s16(sample * 2, int(wave * envelope * 14000))
	stream.data = bytes
	return stream

func bind_run(owner) -> void:
	run = owner
	run.progression_applied.connect(on_applied)
	run.pause.changed.connect(sync_pause)

func allowed() -> bool:
	if not is_instance_valid(run) or run.phase != "active" or not run.combat_audio.enabled: return false
	for token in run.pause.snapshot().values():
		if token.reason not in ["level", "promotion"]: return false
	return true

func on_applied(kind: StringName, _id: StringName, _actor: int) -> void:
	if not allowed(): return
	player.stop()
	player.stream = streams[kind]
	player.play()
	played += 1

func sync_pause(_state: Dictionary) -> void:
	if not allowed(): player.stop()

func _process(_delta: float) -> void:
	if player.playing and (not is_instance_valid(run) or run.phase != "active" or not run.combat_audio.enabled): player.stop()

func _exit_tree() -> void:
	player.stop()
	if is_instance_valid(run):
		if run.progression_applied.is_connected(on_applied): run.progression_applied.disconnect(on_applied)
		if run.pause.changed.is_connected(sync_pause): run.pause.changed.disconnect(sync_pause)
