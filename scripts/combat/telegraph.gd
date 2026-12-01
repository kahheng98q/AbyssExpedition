extends Node2D

var geometry: String = "circle"
var radius: float = 13.0
var direction: Vector2 = Vector2.RIGHT
var angle: float = 70.0
var expires: int = 0
var impact: bool = false
var style: StringName = &"hostile"
var tint: Color = Color("f3dc9e")

func _process(_delta: float) -> void:
	if style != &"hostile": queue_redraw()

func contains(point: Vector2) -> bool:
	if geometry == "cone": return load("res://scripts/combat/melee_arc.gd").contains(position, direction, radius, angle, point)
	return position.distance_to(point) <= radius

func _draw() -> void:
	if style == &"astral_ring":
		# Friendly Astral Wheel Limit Break / Shockwave ring (dark outline + semantic hero/gold/mint/frost/violet tint).
		var ink := Color("09131e", 0.85)
		draw_circle(Vector2.ZERO, radius, Color(tint.r, tint.g, tint.b, 0.14))
		draw_arc(Vector2.ZERO, radius + 1.0, 0.0, TAU, 28, ink, 3.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(tint, 0.92), 2.0)
		draw_arc(Vector2.ZERO, maxf(4.0, radius * 0.62), 0.0, TAU, 20, Color(tint, 0.45), 1.0)
		return
	if style == &"starfall":
		# Friendly Star Hunter celestial targeting sigil (gold + light cyan, never enemy orange/red).
		var ink := Color("09131e", 0.85)
		var gold := Color("f8dfa0", 0.9)
		var sky := Color("8ad8ff", 0.85)
		draw_circle(Vector2.ZERO, radius, Color(0.38, 0.68, 0.95, 0.16))
		draw_arc(Vector2.ZERO, radius + 1.0, 0.0, TAU, 20, ink, 3.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, sky, 1.0)
		# Crisp starlight crosshair + vertical descent beam.
		draw_line(Vector2(0, -28), Vector2(0, 0), Color("fff6cc", 0.75), 2.0)
		draw_rect(Rect2(-5, -1, 11, 3), ink)
		draw_rect(Rect2(-1, -5, 3, 11), ink)
		draw_rect(Rect2(-4, 0, 9, 1), gold)
		draw_rect(Rect2(0, -4, 1, 9), gold)
		return
	if style == &"ember_burst":
		# Friendly Elemental Sage warm amber splash ring (strictly warm amber-gold, avoiding enemy red).
		var ink := Color("09131e", 0.85)
		var amber := Color("f2b97e", 0.9)
		var hi := Color("fff1cc", 0.95)
		draw_circle(Vector2.ZERO, radius, Color(0.92, 0.72, 0.42, 0.16))
		draw_arc(Vector2.ZERO, radius + 1.0, 0.0, TAU, 24, ink, 3.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, amber, 2.0)
		for i in range(6):
			var p := (Vector2.from_angle(i * TAU / 6.0) * (radius - 2.0)).round()
			draw_rect(Rect2(p.x - 1, p.y - 1, 2, 2), hi)
		return
	var color = Color(1, 0.25, 0.22, 0.55) if impact else Color(1, 0.75, 0.2, 0.28)
	var outline = Color(1, 0.35, 0.3) if impact else Color(1, 0.8, 0.3)
	if geometry == "cone":
		var points = PackedVector2Array([Vector2.ZERO])
		for i in range(19):
			points.append(direction.rotated(deg_to_rad(-angle / 2.0 + angle * i / 18.0)) * radius)
		draw_colored_polygon(points, color)
		points.append(Vector2.ZERO)
		draw_polyline(points, outline, 2)
	else:
		draw_circle(Vector2.ZERO, radius, color)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 32, outline, 2)
		draw_line(Vector2(-5, 0), Vector2(5, 0), outline)
		draw_line(Vector2(0, -5), Vector2(0, 5), outline)
