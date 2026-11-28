extends "res://tests/progression_polish_graphical_check.gd"

func run_check() -> void:
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.grab_focus()
	var app = app_for("aren")
	app.run.progression.pending = 1
	app.run.choices.present(app.run)
	await settle()
	var page = app.modal_host.get_child(0)
	for card in page.cards:
		var duration = int(card.get_meta("reveal_end_usec", 0)) - int(card.get_meta("reveal_start_usec", 0))
		print("REVEAL slot=%d usec=%d" % [card.slot, duration])
		check(duration >= 180000 and duration <= 270000, "180ms reveal is actual reading time, not accelerated engine time")
	app.free()
	paused = false
	await process_frame
	for error in errors.snapshot(): check(false, error)
	OS.remove_logger(errors)
	print("007 REVEAL WALL CLOCK: %d assertions, %d failures" % [assertions, failures])
	quit(0 if failures == 0 else 1)
