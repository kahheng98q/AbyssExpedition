extends SceneTree
## Repack the approved redesign at 1:1; derive simple integer cutout poses.
const SOURCE = "res://assets/actors/aren-pixelsnapper-source.png"
const SOURCE_SHA256 = "fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1"
const CELL = Vector2i(96, 96)
const CROPS = [Rect2i(16, 6, 55, 83), Rect2i(94, 6, 45, 83), Rect2i(162, 6, 55, 83), Rect2i(239, 6, 46, 83)]
const ORIGINS = [Vector2i(20, 12), Vector2i(26, 12), Vector2i(20, 12), Vector2i(25, 12)]
# Isolated blade/guard/hand region relative to each source crop, not a body redraw.
const WEAPONS = [Rect2i(0, 25, 18, 29), Rect2i(30, 29, 15, 30), Rect2i(39, 25, 16, 29), Rect2i(0, 29, 15, 30)]
const COUNTS = {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}

func empty_frame() -> Image:
	var image = Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image

func base_pose(source: Image, direction: int, identity: String = "single") -> Image:
	var base = empty_frame()
	base.blit_rect(source, CROPS[direction], ORIGINS[direction])
	if identity == "single": return base
	var image = empty_frame()
	var weapon: Rect2i = Rect2i(WEAPONS[direction].position + ORIGINS[direction], WEAPONS[direction].size)
	if identity == "dual":
		var extra = base.get_region(weapon)
		if direction in [0, 2]:
			extra.flip_x()
			var clearance = -8 if direction == 2 else 0
			image.blit_rect(extra, Rect2i(Vector2i.ZERO, extra.get_size()), Vector2i(96 - weapon.end.x + clearance, weapon.position.y))
		else:
			image.blit_rect(extra, Rect2i(Vector2i.ZERO, extra.get_size()), weapon.position + Vector2i(8 if direction == 1 else -8, 5))
	else:
		# Continue the existing blade eight pixels along its own diagonal.
		var extension = Rect2i(weapon.position, Vector2i(weapon.size.x, 15))
		image.blit_rect(base, extension, extension.position + Vector2i(-3 if direction in [0, 3] else 3, -8))
	image.blend_rect(base, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
	return image

func animate(base: Image, direction: int, state: String, frame: int) -> Image:
	if state == "idle" and frame == 0: return base.duplicate()
	var image = empty_frame()
	var aim: Vector2i = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][direction]
	var weapon: Rect2i = Rect2i(WEAPONS[direction].position + ORIGINS[direction], WEAPONS[direction].size)
	for y in range(96):
		for x in range(96):
			if base.get_pixel(x, y).a == 0: continue
			var at = Vector2i(x, y)
			match state:
				"idle":
					if y < 83: at.y += [0, 1, 1, 0][frame]
				"move":
					if y >= 83:
						at.y -= ([0, 1, 2, 0, 0, 0] if x < 48 else [0, 0, 0, 0, 1, 2])[frame]
					elif y < 77: at.y += [0, 1, 0, 0, 1, 0][frame]
					if y in range(64, 83): at.x += [0, 1, 2, 0, -1, -2][frame]
				"attack":
					if y < 83: at += aim * [-2, -1, 4, 1][frame]
					if weapon.has_point(Vector2i(x, y)): at += aim * [-3, -2, 6, 2][frame]
				"hurt":
					if y < 83: at -= aim * (3 if frame == 0 else 1)
				"death":
					if frame in [1, 2]:
						at.x += int((94 - y) * (0.07 if frame == 1 else 0.13))
						at.y = 94 - int((94 - y) * (0.88 if frame == 1 else 0.68))
					elif frame >= 3:
						at.x = 5 + 94 - y
						at.y = 94 - int((x - 12) * [0.75, 0.6, 0.45][frame - 3])
			if Rect2i(Vector2i.ZERO, CELL).has_point(at): image.blit_rect(base, Rect2i(x, y, 1, 1), at)
	return image

func _initialize() -> void:
	if FileAccess.get_sha256(SOURCE) != SOURCE_SHA256:
		printerr("Approved Aren source changed; review crops before baking")
		quit(1)
		return
	var source = Image.new()
	if source.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE)) != OK:
		quit(1)
		return
	var error = OK
	var turnaround = Image.create(384, 96, false, Image.FORMAT_RGBA8)
	turnaround.fill(Color.TRANSPARENT)
	for identity in ["single", "dual", "long"]:
		var atlas = Image.create(2112, 384, false, Image.FORMAT_RGBA8)
		atlas.fill(Color.TRANSPARENT)
		for direction in range(4):
			var base = base_pose(source, direction, identity)
			if identity == "single": turnaround.blit_rect(base, Rect2i(Vector2i.ZERO, CELL), Vector2i(direction * 96, 0))
			var column: int = 0
			for state in COUNTS:
				for frame in range(COUNTS[state]):
					atlas.blit_rect(animate(base, direction, state, frame), Rect2i(Vector2i.ZERO, CELL), Vector2i(column * 96, direction * 96))
					column += 1
		var suffix = "" if identity == "single" else "-" + identity
		error |= atlas.save_png("res://assets/actors/aren%s-atlas.png" % suffix)
	error |= base_pose(source, 0).get_region(Rect2i(32, 16, 32, 32)).save_png("res://assets/actors/aren-portrait.png")
	DirAccess.make_dir_recursive_absolute("res://docs/validation/aren-redesign-20261127")
	turnaround.resize(768, 192, Image.INTERPOLATE_NEAREST)
	error |= turnaround.save_png("res://docs/validation/aren-redesign-20261127/turnaround.png")
	print("AREN ART: original pixels at 1:1; three 88-frame 96px cutout atlases; error=", error)
	quit(error)
