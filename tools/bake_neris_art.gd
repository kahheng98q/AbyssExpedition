extends SceneTree
## Repack the approved Pixel Snapper pixels; no repainting or resizing of the hero.
const Rig = preload("res://tools/pixel_rig_animator.gd")
const SOURCE = "res://assets/actors/neris-pixelsnapper-source.png"
const SOURCE_SHA256 = "d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05"
const CELL = Vector2i(96, 96)
const CROPS = [Rect2i(11, 4, 54, 85), Rect2i(85, 6, 43, 83), Rect2i(148, 5, 51, 84), Rect2i(215, 6, 50, 83)]
const ORIGINS = [Vector2i(18, 10), Vector2i(28, 12), Vector2i(24, 11), Vector2i(22, 12)]
const COUNTS = {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}

func base_pose(source: Image, direction: int) -> Image:
	var image = Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.blit_rect(source, CROPS[direction], ORIGINS[direction])
	return image

func animate(base: Image, direction: int, state: String, frame: int) -> Image:
	var cfg := {
		"role": "bow",
		"head_ratio": 0.45,
		"leg_height": 13,
		"origin_x": ORIGINS[direction].x,
	}
	return Rig.animate(base, direction, state, frame, cfg)

func _initialize() -> void:
	if FileAccess.get_sha256(SOURCE) != SOURCE_SHA256:
		printerr("Approved Pixel Snapper source changed; review crops before rebaking")
		quit(1)
		return
	var source = Image.new()
	source.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE))
	var atlas = Image.create(CELL.x * 22, CELL.y * 4, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var turnaround = Image.create(CELL.x * 4, CELL.y, false, Image.FORMAT_RGBA8)
	turnaround.fill(Color.TRANSPARENT)
	for direction in range(4):
		var base = base_pose(source, direction)
		turnaround.blit_rect(base, Rect2i(Vector2i.ZERO, CELL), Vector2i(direction * CELL.x, 0))
		var column: int = 0
		for state in COUNTS:
			for frame in range(COUNTS[state]):
				atlas.blit_rect(animate(base, direction, state, frame), Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, direction * CELL.y))
				column += 1
	var error = atlas.save_png("res://assets/actors/neris-atlas.png")
	var portrait = base_pose(source, 0).get_region(Rect2i(32, 16, 32, 32))
	error |= portrait.save_png("res://assets/actors/neris-portrait.png")
	DirAccess.make_dir_recursive_absolute("res://docs/validation/neris-pixelsnapper-20261127")
	turnaround.resize(768, 192, Image.INTERPOLATE_NEAREST)
	error |= turnaround.save_png("res://docs/validation/neris-pixelsnapper-20261127/turnaround.png")
	print("NERIS SNAP ART: 88 96x96 cells; approved source pixels preserved at 1:1; error=", error)
	quit(error)
