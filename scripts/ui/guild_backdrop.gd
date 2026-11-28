extends Control

# Original procedural stone hall. Decoration has no gameplay state or RNG.
var time: float = 0
var elapsed: float = 0
var coast: bool = false
const SHORE = preload("res://assets/world/coast-0.png")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 0.1: return
	time = fmod(time + elapsed, 60.0)
	elapsed = 0
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b141e"))
	if coast:
		draw_texture_rect(SHORE, Rect2(Vector2.ZERO, size), false, Color("748d92"))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.06, 0.1, 0.36))
		return
	# Low-contrast masonry, a vaulted sea window, two torchlit pilasters.
	for y in range(0, int(size.y), 24):
		for x in range(-40 if y % 48 == 0 else 0, int(size.x), 80):
			draw_rect(Rect2(x + 1, y + 1, 78, 22), Color("101d27") if (x + y) % 3 == 0 else Color("0e1923"))
	var center = Vector2(size.x * 0.5, size.y * 0.43).round()
	var arch = PackedVector2Array([center + Vector2(-128, 96), center + Vector2(-128, -20), center + Vector2(-80, -90), center + Vector2(0, -132), center + Vector2(80, -90), center + Vector2(128, -20), center + Vector2(128, 96)])
	draw_colored_polygon(arch, Color("1b303c"))
	draw_polyline(arch, Color("405053"), 3)
	draw_circle(center + Vector2(42, -57), 17, Color("526765"))
	draw_circle(center + Vector2(48, -61), 16, Color("1b303c"))
	for y in range(10, 95, 10):
		draw_line(center + Vector2(-124, y), center + Vector2(124, y), Color("253c45"))
	for x in [-64, 0, 64]:
		draw_line(center + Vector2(x, -90 if x != 0 else -130), center + Vector2(x, 96), Color("111f29"), 5)
	for x in [8.0, size.x - 20]:
		draw_rect(Rect2(x, 0, 12, size.y), Color("243039"))
		draw_line(Vector2(x + 2, 0), Vector2(x + 2, size.y), Color("4a4c43"))
		var y = size.y * 0.4
		draw_rect(Rect2(x - 2, y - 15, 16, 22), Color("534632"))
		draw_rect(Rect2(x + 3, y - 17, 6, 16), Color("e1b66f"))
		draw_rect(Rect2(x + 5, y - 14, 2, 10), Color("ffe7a5"))
		draw_circle(Vector2(x + 6, y - 5), 34, Color(1, 0.7, 0.35, 0.045 + sin(time * 1.5) * 0.01))
	draw_rect(Rect2(0, size.y - 44, size.x, 44), Color("0c151d"))
	draw_line(Vector2(0, size.y - 26), Vector2(size.x, size.y - 26), Color("3f4848"))
