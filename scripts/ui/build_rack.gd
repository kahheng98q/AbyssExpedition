extends Control

var run
var entries: Array = []
var notice: String = ""
var notice_color: Color = ProgressionStyle.GOLD
var born: int = -200

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func bind_run(owner) -> void:
	run = owner
	run.progression_applied.connect(on_applied)

func on_applied(kind: StringName, id: StringName, actor_id: int) -> void:
	entries = run.progression.stacks.keys()
	entries.sort()
	born = run.clock.tick
	if kind == &"promotion":
		var actor = run.actor_by_id(actor_id)
		notice = "%s  /  %s" % [actor.definition.display_name, String(id).capitalize()]
		notice_color = ProgressionStyle.GOLD
	else:
		notice = "%s  /  RANK %d" % [run.catalog.upgrades[id].label, run.progression.stacks[id]]
		notice_color = ProgressionStyle.tint(id)
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(run) or notice.is_empty(): return
	if run.clock.tick - born >= 100: notice = ""
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(run): return
	var font := UITheme.body_font()
	for i in mini(entries.size(), 12):
		var id = entries[i]
		var x = 12 + i * 31
		var slot_tint := ProgressionStyle.tint(id)
		draw_rect(Rect2(x, 285, 28, 22), UITheme.OUTLINE)
		draw_rect(Rect2(x + 1, 286, 26, 20), UITheme.PANEL)
		draw_rect(Rect2(x + 1, 286, 26, 20), Color("3d5662"), false, 1)
		draw_rect(Rect2(x + 2, 287, 24, 1), slot_tint.darkened(0.35))
		ProgressionStyle.draw_icon_16(self, id, Vector2(x + 3, 288), slot_tint)
		var stack_text := str(run.progression.stacks[id])
		draw_string(font, Vector2(x + 21, 304), stack_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.OUTLINE)
		draw_string(font, Vector2(x + 20, 303), stack_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ProgressionStyle.TEXT)
	var age: int = run.clock.tick - born
	if notice.is_empty() or age >= 100: return
	var alpha = clampf((100 - age) / 25.0, 0, 1)
	var banner_rect := Rect2(186, 118, 268, 30)
	draw_rect(banner_rect, Color(UITheme.OUTLINE, alpha * 0.96))
	draw_rect(banner_rect.grow(-1), Color(UITheme.PANEL, alpha * 0.95))
	draw_rect(banner_rect.grow(-2), Color(notice_color, alpha * 0.85), false, 1)
	draw_rect(Rect2(188, 120, 4, 26), Color(notice_color, alpha))
	var width = font.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(floorf(320 - width / 2), 137), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(notice_color, alpha))
