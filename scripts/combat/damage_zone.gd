extends Node2D

var run
var expires: int
var next_tick: int
var period: int = 30
var radius: float = 24
var damage: float = 9
var pull: bool = false
var pull_speed: float = 30
var _last_tick: int = -1

func simulate(tick: int) -> void:
	if tick >= expires:
		queue_free()
		return
	for actor in run.enemies:
		if actor.health.dead or actor.position.distance_to(position) > radius: continue
		if pull:
			if not actor.resistant:
				actor.position = actor.position.move_toward(position, pull_speed / 60.0).clamp(Vector2(12, 12), Vector2(948, 528))
			else: actor.health.hurt_until = tick + 2
		elif tick >= next_tick:
			run.queue_hit(actor, damage, Vector2.ZERO, 0, false, false, &"void")
	if tick >= next_tick: next_tick = tick + period

func _process(_delta: float) -> void:
	if run == null or run.clock.tick != _last_tick:
		_last_tick = run.clock.tick if run != null else -1
		queue_redraw()

func _draw() -> void:
	var tick_now: int = run.clock.tick if run != null else 0
	var remaining: int = maxi(1, expires - tick_now)
	var fade: float = clampf(remaining / 12.0, 0.0, 1.0)
	var rot: float = tick_now * (0.065 if pull else 0.032)
	var ink := Color("09131e", 0.82 * fade)
	var ring := Color("b47ef2", 0.86 * fade)
	var hi := Color("ebe0ff", 0.9 * fade)
	# Subtle void interior fill (stays dark & translucent so enemies & telegraphs read clearly).
	draw_circle(Vector2.ZERO, radius, Color(0.24, 0.11, 0.40, (0.24 if pull else 0.18) * fade))
	# Stepped dark-outlined pixel-art runic perimeter.
	var segs: int = 8 if pull else 6
	var step_a: float = TAU / float(segs)
	for i in range(segs):
		var a0: float = rot + i * step_a
		var a1: float = a0 + step_a * 0.62
		draw_arc(Vector2.ZERO, radius + 1.0, a0, a1, 6, ink, 3.0)
		draw_arc(Vector2.ZERO, radius, a0, a1, 6, ring, 1.0)
		var pip := (Vector2.from_angle(a0 + step_a * 0.81) * radius).round()
		draw_rect(Rect2(pip.x - 1, pip.y - 1, 2, 2), hi)
	# Center pulsing rune diamond.
	var pulse: int = 3 + ((tick_now / 8) % 2)
	draw_rect(Rect2(-pulse - 1, -1, (pulse + 1) * 2 + 1, 3), ink)
	draw_rect(Rect2(-1, -pulse - 1, 3, (pulse + 1) * 2 + 1), ink)
	draw_rect(Rect2(-pulse, 0, pulse * 2 + 1, 1), ring)
	draw_rect(Rect2(0, -pulse, 1, pulse * 2 + 1), ring)
	if pull:
		# Rotating inward-spiraling gravity streaks pulling toward the singularity core.
		for i in range(6):
			var phase: float = fmod(tick_now * 0.045 + i / 6.0, 1.0)
			var r_outer: float = lerpf(radius - 2.0, 5.0, phase)
			var r_inner: float = maxf(3.0, r_outer - 7.0)
			var a: float = -rot * 1.4 + i * (TAU / 6.0) + phase * 0.9
			var p0 := (Vector2.from_angle(a) * r_outer).round()
			var p1 := (Vector2.from_angle(a + 0.25) * r_inner).round()
			draw_line(p0, p1, ink, 3.0)
			draw_line(p0, p1, hi if phase > 0.55 else ring, 1.0)
