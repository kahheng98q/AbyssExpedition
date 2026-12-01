extends Node2D

var direction: Vector2 = Vector2.RIGHT
var reach: float = 48.0
var angle: float = 100.0
var expires: int = 0
var run
var color: Color = Color(0.7, 1, 0.95)
var visual_offset: Vector2 = Vector2.ZERO
var is_companion: bool = false
var sword_visual: Dictionary = {}
var _last_tick: int = -1

static func contains(origin: Vector2, facing: Vector2, radius: float, degrees: float, point: Vector2) -> bool:
	var difference = point - origin
	return difference.length() <= radius and (difference.is_zero_approx() or facing.dot(difference.normalized()) >= cos(deg_to_rad(degrees * 0.5)))

func _process(_delta: float) -> void:
	if run == null or run.clock.tick != _last_tick:
		_last_tick = run.clock.tick if run != null else -1
		queue_redraw()

func _draw() -> void:
	if not sword_visual.is_empty() and run != null and not (run is Node and run.get_meta("sword_presentation_disabled", false)):
		SwordPresentation.draw_arc(self, sword_visual, run.clock.tick, color)
		return
	var tick_now: int = run.clock.tick if run != null else 4
	var born: int = expires - 10 if run != null else 0
	var fallback := {"born_tick": born, "expires_tick": born + 10, "activation_id": 1, "identity": &"single", "arc_kind": &"base", "direction": direction, "reach": reach, "angle": angle, "visual_offset": visual_offset, "is_companion": is_companion, "fifth": false, "burn": false, "frost": false}
	SwordPresentation.draw_arc(self, fallback, tick_now, color)
