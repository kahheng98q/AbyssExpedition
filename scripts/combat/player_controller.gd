class_name PlayerController
extends RefCounted

static func movement(left: float, right: float, up: float, down: float) -> Vector2:
	return Vector2(right - left, down - up).limit_length(1.0)

static func read_movement_actions() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

static func read_dash_action() -> bool:
	return InputMap.has_action("combat_dash") and Input.is_action_just_pressed("combat_dash")

static func simulate(actor, direction: Vector2) -> void:
	if actor.is_hero and actor.run != null and actor.run.dash != null and actor.run.dash.is_dashing(actor.run.clock.tick):
		actor.velocity = actor.run.dash.active_velocity(actor.run.clock.tick)
		actor.move_and_slide()
		actor.position = actor.position.clamp(Vector2(8, 8), Vector2(952, 532))
		actor.knockback = Vector2.ZERO
		return
	var speed_mult: float = 1.0
	if actor.is_hero and actor.run != null and actor.run.astral_wheel != null:
		speed_mult = float(actor.run.astral_wheel.stat_modifiers(actor.run.clock.tick).speed_mult)
	actor.velocity = direction.limit_length(1.0) * actor.stats.speed * speed_mult + actor.knockback
	actor.move_and_slide()
	actor.position = actor.position.clamp(Vector2(8, 8), Vector2(952, 532))
	actor.knockback = actor.knockback.move_toward(Vector2.ZERO, 9.0)
