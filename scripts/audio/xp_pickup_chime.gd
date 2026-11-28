extends Node

# Original synthesized one-voice XP pickup cue, isolated from the eight combat voices.
# Presentation only: never queued, dropped while paused/disabled, no gameplay RNG.
const SCALE = [1.0, 1.122, 1.26, 1.414, 1.498, 1.682]
var run
var player: AudioStreamPlayer
var played: int = 0
var streak: int = 0
var last_play_tick: int = -100
static var stream: AudioStreamWAV

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.max_polyphony = 1
	player.bus = "CombatSFX"
	player.volume_db = -20.0
	add_child(player)
	if stream == null: stream = synthesize()

static func synthesize() -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var duration = 0.055
	var bytes = PackedByteArray()
	bytes.resize(int(duration * wav.mix_rate) * 2)
	for sample in bytes.size() / 2:
		var time = float(sample) / wav.mix_rate
		var envelope = minf(time / 0.004, 1.0) * exp(-time * 55.0)
		var wave = sin(TAU * 880.0 * time) + 0.3 * sin(TAU * 1760.0 * time)
		bytes.encode_s16(sample * 2, int(wave * envelope * 9000))
	wav.data = bytes
	return wav

func bind_run(owner) -> void:
	run = owner
	run.xp_collected.connect(on_collected)

func allowed() -> bool:
	return is_instance_valid(run) and run.phase == "active" and run.combat_audio != null and run.combat_audio.enabled and not run.pause.is_blocked()

func on_collected(_from: Vector2, _amount: int) -> void:
	if not allowed(): return
	var tick: int = run.clock.tick
	if tick - last_play_tick < 3: return
	streak = mini(streak + 1, SCALE.size() - 1) if tick - last_play_tick <= 22 else 0
	last_play_tick = tick
	player.stop()
	player.stream = stream
	player.pitch_scale = SCALE[streak]
	player.play()
	played += 1

func _process(_delta: float) -> void:
	if player.playing and not allowed(): player.stop()

func _exit_tree() -> void:
	if player != null: player.stop()
	if is_instance_valid(run) and run.xp_collected.is_connected(on_collected): run.xp_collected.disconnect(on_collected)
