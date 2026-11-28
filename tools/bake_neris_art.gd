extends SceneTree
## Repack the approved Pixel Snapper pixels; no repainting or resizing of the hero.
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
	if state == "idle" and frame == 0: return base.duplicate()
	var image = Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var aim: Vector2i = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][direction]
	for y in range(CELL.y):
		for x in range(CELL.x):
			var color = base.get_pixel(x, y)
			if color.a == 0: continue
			var at = Vector2i(x, y)
			match state:
				"idle":
					if y < 82: at.y += [0, 1, 1, 0][frame]
					if y in range(64, 82) and x in range(30, 66): at.x += [0, 1, 0, -1][frame]
				"move":
					if y >= 83:
						at.y -= ([0, 1, 2, 0, 0, 0] if x < 48 else [0, 0, 0, 0, 1, 2])[frame]
					elif y < 76: at.y += [0, 1, 0, 0, 1, 0][frame]
					if y in range(64, 83) and x in range(30, 66): at.x += [0, 1, 2, 0, -1, -2][frame]
				"attack":
					if y < 82: at += aim * [-1, -2, 3, 1][frame]
					# Pull/release the existing bow/hand pixels instead of drawing a new bow.
					if y in range(36, 72) and ((direction == 1 and x > 59) or (direction == 3 and x < 36)):
						at.x -= aim.x * [0, 3, -2, 0][frame]
				"hurt":
					if y < 83: at -= aim * (3 if frame == 0 else 1)
				"death":
					if frame in [1, 2]:
						at.x += int((94 - y) * (0.07 if frame == 1 else 0.13))
						at.y = 94 - int((94 - y) * (0.88 if frame == 1 else 0.68))
					elif frame >= 3:
						at.x = 5 + 94 - y
						at.y = 94 - int((x - ORIGINS[direction].x) * [0.75, 0.6, 0.45][frame - 3])
			# Copy bytes, avoiding float Color round-trip changes to the approved palette.
			if Rect2i(Vector2i.ZERO, CELL).has_point(at): image.blit_rect(base, Rect2i(x, y, 1, 1), at)
	return image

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
