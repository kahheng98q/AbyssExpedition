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
	var base: String = {"swordsman": "SWORD", "archer": "BOW", "mage": "ARCANE"}.get(String(hero.base_profession.id), "HERO")
	return ("ABYSS · " + base) if hero.faction == &"abyss" else base

static func route(hero: CharacterDefinition) -> String:
	if hero.faction == &"abyss": return "Awakened Abyss unit · playable immediately"
	match hero.acquisition_route:
		"starter": return "Founding member"
		"story": return "Rescue on the coast · stay in the circle for 30 seconds"
	return "Guild summons · 50% per draw · exchange for 5 tokens"

static func passive_text(hero: CharacterDefinition) -> String:
	var skill = hero.passive
	var label: String = String(skill.id).replace("_", " ").capitalize()
	match String(skill.effect_kind):
		"incoming_reduction": return "%s · Take %.0f%% less damage" % [label, skill.magnitude * 100]
		"starting_speed": return "%s · Move %.0f%% faster" % [label, skill.magnitude * 100]
		"starting_frequency": return "%s · Attack %.0f%% faster" % [label, skill.magnitude * 100]
		"starting_reach": return "%s · %.0f%% more reach" % [label, skill.magnitude * 100]
		"fifth_damage": return "%s · Every %d%s attack deals %.0f%% more damage" % [label, skill.activation_interval, "th" if skill.activation_interval != 3 else "rd", skill.magnitude * 100]
		"ember_strikes": return "%s · Every %d%s shot deals +%.0f%% damage and inflicts Burn" % [label, skill.activation_interval, "rd" if skill.activation_interval == 3 else "th", skill.magnitude * 100]
		"party_heal": return "%s · Every %ds, restore %.0f%% health" % [label, skill.period_ticks / 60, skill.magnitude * 100]
		"interval_guard": return "%s · Every %ds, guard against %.0f%% of the next hit" % [label, skill.period_ticks / 60, skill.magnitude * 100]
		"periodic_brood_swarm": return "%s · Every %ds, launch 3 homing brood-bolts (%.0f%% ATK)" % [label, skill.period_ticks / 60, skill.magnitude * 100]
		"periodic_tide_eruption": return "%s · Every %ds, call a Tide Eruption (%.0f%% ATK AoE)" % [label, skill.period_ticks / 60, skill.magnitude * 100]
	return label + " · " + String(skill.effect_kind).replace("_", " ") + " · " + str(skill.magnitude)
