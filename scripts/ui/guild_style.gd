extends RefCounted

# Presentation only; scoped to guild screens, never the combat HUD or DEV panel.
const INK = UITheme.INK
const PANEL = UITheme.PANEL
const GOLD = UITheme.GOLD
const LIGHT = UITheme.LIGHT
const MUTED = UITheme.MUTED
const TEAL = UITheme.TEAL

static func box(fill: Color, edge: Color, padding: int = 8) -> StyleBoxFlat:
	var result = StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = edge
	result.set_border_width_all(1)
	result.border_width_bottom = 2
	result.set_content_margin_all(padding)
	result.corner_radius_top_left = 4
	result.corner_radius_bottom_right = 4
	result.corner_detail = 1
	return result

static func make_theme() -> Theme:
	return UITheme.make_game_theme()

static func text(parent: Node, value: String, font_size: int = 11, color: Color = LIGHT) -> Label:
	var item = Label.new()
	item.text = value
	if font_size >= 18:
		UITheme.style_title(item, font_size, color)
	else:
		UITheme.style_label(item, font_size, color)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

static func wrap(parent: Node, value: String, font_size: int = 10, color: Color = MUTED) -> Label:
	var item = text(parent, value, font_size, color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return item

static func action(parent: Node, value: String, callback: Callable, primary: bool = false) -> Button:
	var item = Button.new()
	item.text = value
	item.custom_minimum_size.y = 28
	item.pressed.connect(callback)
	if primary:
		UITheme.apply_primary_button(item)
	# Color feedback works for keyboard focus as well as hover, without moving hitboxes.
	item.mouse_entered.connect(func(): item.self_modulate = Color("fff4d7"))
	item.mouse_exited.connect(func(): item.self_modulate = Color.WHITE)
	parent.add_child(item)
	return item

static func surface(parent: Node, _fill: Color = PANEL) -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box("surface", 8, 7))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var content = VBoxContainer.new()
	panel.add_child(content)
	return content

static func role(hero: CharacterDefinition) -> String:
	return {"swordsman": "SWORD", "archer": "BOW", "mage": "ARCANE"}.get(String(hero.base_profession.id), "HERO")

static func route(hero: CharacterDefinition) -> String:
	match hero.acquisition_route:
		"starter": return "Founding member"
		"story": return "Rescue on the coast · stay in the circle for 30 seconds"
	return "Guild summons · 50% per draw · exchange for 5 tokens"

static func passive_text(hero: CharacterDefinition) -> String:
	var skill = hero.passive
	match String(skill.effect_kind):
		"incoming_reduction": return "%s · Take %.0f%% less damage" % [String(skill.id).capitalize(), skill.magnitude * 100]
		"starting_speed": return "%s · Move %.0f%% faster" % [String(skill.id).capitalize(), skill.magnitude * 100]
		"starting_reach": return "%s · %.0f%% more reach" % [String(skill.id).capitalize(), skill.magnitude * 100]
		"fifth_damage": return "%s · Every fifth attack deals %.0f%% more damage" % [String(skill.id).capitalize(), skill.magnitude * 100]
		"party_heal": return "%s · Every %ds, heal the most wounded ally for %.0f%% health" % [String(skill.id).capitalize(), skill.period_ticks / 60, skill.magnitude * 100]
		"interval_guard": return "%s · Every %ds, guard against %.0f%% of the next hit" % [String(skill.id).capitalize(), skill.period_ticks / 60, skill.magnitude * 100]
	return String(skill.id).capitalize() + " · " + String(skill.effect_kind).replace("_", " ") + " · " + str(skill.magnitude)
