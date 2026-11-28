extends "res://scripts/ui/screen.gd"

signal resume_requested
signal abandon_requested
signal quit_requested
var confirmation: Button

func _ready() -> void:
	build(360)
	title("Expedition Paused", 24, UITheme.TEAL)
	label("Combat and active time are frozen.", 11, UITheme.MUTED)
	button("Resume", func(): resume_requested.emit(), true).grab_focus()
	confirmation = button("Abandon expedition…", confirm_abandon)
	button("Quit game", func(): quit_requested.emit())

func confirm_abandon() -> void:
	if confirmation.text == "Confirm abandonment": abandon_requested.emit()
	else:
		confirmation.text = "Confirm abandonment"
		armed_at = Time.get_ticks_msec() + 180
