extends "res://scripts/ui/screen.gd"

signal retry_requested
signal new_requested
signal selection_requested
var summary: Dictionary

func _ready() -> void:
	var victory: bool = summary.outcome == "victory"
	build(560, "ornate" if victory else "alert")
	column.add_theme_constant_override("separation", 3)
	var color = UITheme.GOLD_BRIGHT if victory else UITheme.CORAL
	title(String(summary.outcome).capitalize(), 28, color, true, Color.WHITE if victory else Color("e68c6b"))
	if summary.has("rewards") and victory: label("CHAPTER 1 / AETHERAN COAST · Completion saved", 11, UITheme.TEAL)
	label("%s  /  seed %d" % [summary.hero_name, summary.seed], 13, UITheme.LIGHT)
	label("Active time %s    •    RUN Lv%d    •    %d kills" % [summary.time, summary.level, summary.kills])
	if summary.has("rewards"):
		if summary.participants.size() > 1:
			label("Party: " + ", ".join(summary.participants.map(func(id): return String(id).capitalize())), 10, UITheme.MUTED)
		else:
			label("Hero: " + String(summary.hero_name), 10, UITheme.MUTED)
		label("RUN level, upgrades and branches reset next expedition.", 10, UITheme.MUTED)
		label("Saved: +%d recruitment tickets%s" % [summary.rewards.get("tickets", 0), " · Sera recruited!" if summary.rewards.get("sera", false) else ""], 11, UITheme.GOLD)
		label("Collection changed. Retry starts BASE / RUN Lv1 with the same seed." if summary.get("starting_changed", false) else "Retry keeps the seed; matching starts and decisions repeat randomness.", 10, UITheme.MUTED)
	else:
		label("Run upgrades reset. Matching starts and decisions repeat randomness.", 10, UITheme.MUTED)
	button("Retry  /  same hero and seed", func(): retry_requested.emit(), true).grab_focus()
	button("New Expedition  /  new seed", func(): new_requested.emit())
	button("Return to guild", func(): selection_requested.emit())
