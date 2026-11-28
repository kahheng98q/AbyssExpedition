extends Control

var column: VBoxContainer
var panel: PanelContainer
var armed_at: int = 0

func build(width: float = 430, variant: String = "ornate") -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.make_game_theme()
	armed_at = Time.get_ticks_msec() + 180
	var tint = ColorRect.new()
	tint.color = Color(0.02, 0.04, 0.065, 0.94)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tint)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(variant, 20, 14))
	center.add_child(panel)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

func title(text: String, font_size: int = 24, color: Color = UITheme.GOLD, add_divider: bool = true, divider_tint: Color = Color.WHITE) -> Label:
	var item = Label.new()
	item.text = text
	UITheme.style_title(item, font_size, color)
	column.add_child(item)
	if add_divider:
		UITheme.ornate_divider(column, divider_tint)
	return item

func label(text: String, font_size: int = 11, color: Color = Color("dce6e8")) -> Label:
	var item = Label.new()
	item.text = text
	UITheme.style_label(item, font_size, color)
	column.add_child(item)
	return item

func build_scroll(width: float = 570, variant: String = "ornate") -> void:
	build(width, variant)
	panel.remove_child(column)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width - 40, 294)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

func button(text: String, action: Callable, primary: bool = false) -> Button:
	var item = Button.new()
	item.text = text
	item.custom_minimum_size.y = 27
	item.add_theme_font_size_override("font_size", 14)
	if primary:
		UITheme.apply_primary_button(item)
	item.pressed.connect(func():
		if Time.get_ticks_msec() >= armed_at: action.call())
	column.add_child(item)
	return item
