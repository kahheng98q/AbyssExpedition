extends "res://scripts/ui/screen.gd"

signal new_expedition
signal quit_requested

func _ready() -> void:
	build()
	title("Abyss Expedition", 28, UITheme.GOLD_BRIGHT)
	label("RECRUITMENT AND GACHA   /   MILESTONE 3", 10, UITheme.GOLD)
	label("Survive the coast. Build your hero. Defeat the Hierophant.")
	label("WASD / arrows: move    •    Attacks fire automatically")
	label("Collect cyan gems for random upgrades. Escape pauses.")
	label("Boss arrives at 9:00. Victory requires defeating it.")
	label("Original pixel art  •  Offline  •  Earned tickets only", 10, UITheme.MUTED)
	button("New Expedition  →", func(): new_expedition.emit(), true).grab_focus()
	button("Quit", func(): quit_requested.emit())
