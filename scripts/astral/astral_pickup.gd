class_name AstralPickup
extends Node2D

var pickup_id: int = 0
var kind: StringName = &"relic" # &"relic", &"magnet", &"elixir"
var hero_id: StringName = &""
var title: String = ""
var summary: String = ""
var accent: Color = Color("f3dc9e")
var collected: bool = false
var born_tick: int = 0
var run
var last_tick: int = -1

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4

func _process(_delta: float) -> void:
	if collected or not is_instance_valid(run): return
	if run.clock.tick != last_tick:
		last_tick = run.clock.tick
		queue_redraw()

func _draw() -> void:
	if collected: return
	var age: int = maxi(0, (run.clock.tick - born_tick) if is_instance_valid(run) else 0)
	var bob: float = roundf(sin(age * 0.14) * 2.0)
	var ink := Color("070d14")
	var gold := Color("d9b876")
	var bright := Color("f5e8c8")
	# Subtle ground shadow (integer ellipse).
	draw_rect(Rect2(-5, 6, 10, 2), Color(0.03, 0.06, 0.10, 0.55))
	# Expanding subtle aura ring driven by active ticks.
	var phase: float = fmod(float(age), 42.0) / 42.0
	var ring_r: float = roundf(7.0 + phase * 6.0)
	draw_arc(Vector2(0, bob), ring_r, 0.0, TAU, 16, Color(accent, (1.0 - phase) * 0.55), 1.0)
	if kind == &"relic":
		# 14x14 octagonal aged-gold reliquary charm with dark outline and hero accent core.
		draw_rect(Rect2(-5, -7 + bob, 10, 14), ink)
		draw_rect(Rect2(-7, -5 + bob, 14, 10), ink)
		draw_rect(Rect2(-4, -6 + bob, 8, 12), gold)
		draw_rect(Rect2(-6, -4 + bob, 12, 8), gold)
		draw_rect(Rect2(-4, -5 + bob, 8, 1), bright)
		draw_rect(Rect2(-3, -3 + bob, 6, 6), ink)
		draw_rect(Rect2(-2, -2 + bob, 4, 4), accent)
		draw_rect(Rect2(-2, -2 + bob, 2, 1), bright)
	elif kind == &"magnet":
		# 12x12 bright cyan lodestone orb (semantic XP/pickup cyan).
		var cyan := Color("7ed4e6")
		var deep := Color("3b8299")
		draw_rect(Rect2(-4, -6 + bob, 8, 12), ink)
		draw_rect(Rect2(-6, -4 + bob, 12, 8), ink)
		draw_rect(Rect2(-3, -5 + bob, 6, 10), deep)
		draw_rect(Rect2(-5, -3 + bob, 10, 6), deep)
		draw_rect(Rect2(-3, -4 + bob, 6, 7), cyan)
		draw_rect(Rect2(-4, -2 + bob, 8, 4), cyan)
		draw_rect(Rect2(-2, -3 + bob, 2, 2), Color("e8fbff"))
		draw_rect(Rect2(-1, 2 + bob, 2, 2), bright)
	else:
		# 12x14 mint green healing elixir phial (semantic healing mint).
		var mint := Color("a9e8d2")
		var shade := Color("4f9482")
		draw_rect(Rect2(-2, -7 + bob, 4, 3), ink)
		draw_rect(Rect2(-1, -6 + bob, 2, 2), gold)
		draw_rect(Rect2(-4, -4 + bob, 8, 10), ink)
		draw_rect(Rect2(-5, -2 + bob, 10, 7), ink)
		draw_rect(Rect2(-3, -3 + bob, 6, 8), shade)
		draw_rect(Rect2(-4, -1 + bob, 8, 5), mint)
		draw_rect(Rect2(-2, -2 + bob, 2, 3), Color("ecfff8"))
