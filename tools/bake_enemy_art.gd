extends SceneTree
## Deterministic 22-column enemy & boss atlas baker (normal + baked corrupted variants).
## Repacks approved Pixel Snapper native pixels at 1:1 with zero resampling or repainting of idle0.

const COUNTS := {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}

const ENEMIES := [
	{
		"id": "broodling",
		"sha256": "6d43c1fa912a2ce50b9e344b193e370a75d9cee063fc4321783ae25ade5bf498",
		"cell": Vector2i(64, 48),
		"directions": 2,
		"portrait_x_offset": 8,
		"portrait_y_offset": 4,
	},
	{
		"id": "skittering_brinejaw",
		"sha256": "96ea03dd8c6cb3e596f344ffb6061d9d50e28aef211f8a368625e44db13d7c0b",
		"cell": Vector2i(80, 64),
		"directions": 2,
		"portrait_x_offset": 2,
		"portrait_y_offset": 8,
	},
	{
		"id": "saltbound_thrall",
		"sha256": "155afbb2758814ee7bf575f3b771aa3f68748af972066315dc0a9ced5e913c9e",
		"cell": Vector2i(80, 80),
		"directions": 2,
		"portrait_x_offset": 4,
		"portrait_y_offset": 6,
	},
	{
		"id": "lantern_cantor",
		"sha256": "26880fa2fbd48f2bc1dae86452d4958cc745dd4dae1f4d91880a373222599518",
		"cell": Vector2i(80, 80),
		"directions": 2,
		"portrait_x_offset": 0,
		"portrait_y_offset": 6,
	},
	{
		"id": "shellbound_husk",
		"sha256": "38367ae5931fc32bcf971cee2490f86fec4910afd8574f033b65de5b1877e327",
		"cell": Vector2i(96, 96),
		"directions": 2,
		"portrait_x_offset": 0,
		"portrait_y_offset": 12,
	},
	{
		"id": "reef_broodmother",
		"sha256": "b666f010092605093094ce796bf462e436c95a85ac3aecbc8aa0ed680c05c1ed",
		"cell": Vector2i(128, 128),
		"directions": 2,
		"portrait_x_offset": 22,
		"portrait_y_offset": 36,
	},
	{
		"id": "tidebound_hierophant",
		"sha256": "774393c31cde51e845a2069f5ed2cfb7aa8b79d29d643acd5f7edda6300bf77d",
		"cell": Vector2i(128, 160),
		"directions": 4,
		"portrait_x_offset": 0,
		"portrait_y_offset": 16,
	},
]

func find_views(source: Image, expected: int) -> Array[Rect2i]:
	var w: int = source.get_width()
	var h: int = source.get_height()
	var col_has := PackedByteArray()
	col_has.resize(w)
	for x in w:
		for y in h:
			if source.get_pixel(x, y).a > 0.5:
				col_has[x] = 1
				break
	var spans: Array[Vector2i] = []
	var in_span: bool = false
	var start_x: int = 0
	for x in w:
		if col_has[x] == 1 and not in_span:
			in_span = true
			start_x = x
		elif col_has[x] == 0 and in_span:
			in_span = false
			if x - start_x >= 10:
				spans.append(Vector2i(start_x, x - 1))
	if in_span and w - start_x >= 10:
		spans.append(Vector2i(start_x, w - 1))
	if spans.size() != expected:
		spans.clear()
		var q: int = w / expected
		for i in expected:
			spans.append(Vector2i(i * q, (i + 1) * q - 1 if i < expected - 1 else w - 1))
	var rects: Array[Rect2i] = []
	for span in spans:
		var min_y: int = h
		var max_y: int = -1
		var min_x: int = span.y
		var max_x: int = span.x
		for y in h:
			for x in range(span.x, span.y + 1):
				if source.get_pixel(x, y).a > 0.5:
					min_y = mini(min_y, y)
					max_y = maxi(max_y, y)
					min_x = mini(min_x, x)
					max_x = maxi(max_x, x)
		rects.append(Rect2i(min_x, min_y, maxi(1, max_x - min_x + 1), maxi(1, max_y - min_y + 1)))
	return rects

func base_pose(source: Image, crop: Rect2i, cell: Vector2i) -> Dictionary:
	var image := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var ox: int = (cell.x - crop.size.x) / 2
	var oy: int = maxi(0, (cell.y - 2) - crop.size.y)
	image.blit_rect(source, crop, Vector2i(ox, oy))
	return {"image": image, "origin": Vector2i(ox, oy)}

func corrupt_color(c: Color) -> Color:
	if c.a < 0.5:
		return Color(0, 0, 0, 0)
	var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	# Keep crisp dark navy/near-black outlines untouched.
	if lum < 0.14:
		return Color(c.r, c.g, c.b, 1.0)
	var target: Color
	if lum < 0.38:
		target = Color("4a2a6b")
	elif lum < 0.65:
		target = Color("9454cc")
	else:
		target = Color("e2b8ff")
	var shifted: Color = c.lerp(target, 0.48)
	return Color(shifted.r, shifted.g, shifted.b, 1.0)

func make_corrupted_base(base: Image) -> Image:
	var out: Image = base.duplicate()
	var w: int = out.get_width()
	var h: int = out.get_height()
	for y in h:
		for x in w:
			var c: Color = out.get_pixel(x, y)
			if c.a >= 0.5:
				out.set_pixel(x, y, corrupt_color(c))
	return out

func animate(base: Image, origin: Vector2i, cell: Vector2i, direction: int, directions: int, state: String, frame: int) -> Image:
	if state == "idle" and frame == 0:
		return base.duplicate()
	var image := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var aim: Vector2i
	if directions == 2:
		aim = Vector2i.RIGHT if direction == 0 else Vector2i.LEFT
	else:
		aim = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][direction]
	var ground_y: int = cell.y - 2
	var body_h: int = maxi(16, ground_y - origin.y)
	var foot_line: int = ground_y - maxi(6, int(body_h * 0.18))
	var mid_x: int = cell.x / 2
	var sway_band: int = maxi(10, int(cell.x * 0.22))
	for y in range(cell.y):
		for x in range(cell.x):
			var color: Color = base.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var at := Vector2i(x, y)
			match state:
				"idle":
					if y < foot_line:
						at.y += [0, 1, 1, 0][frame]
				"move":
					if y >= foot_line:
						at.y -= ([0, 1, 2, 0, 0, 0] if x < mid_x else [0, 0, 0, 0, 1, 2])[frame]
					else:
						at.y += [0, 1, 0, 0, 1, 0][frame]
					if y >= foot_line - int(body_h * 0.25) and y < foot_line and x >= mid_x - sway_band and x < mid_x + sway_band:
						at.x += [0, 1, 1, 0, -1, -1][frame]
				"attack":
					# Frames 0..1: windup lean-back + slight crouch; Frames 2..3: strike/lunge forward.
					if y < foot_line:
						at += aim * [-2, -3, 3, 1][frame]
						at.y += [1, 1, -1, 0][frame]
				"hurt":
					if y < foot_line + 1:
						at -= aim * (3 if frame == 0 else 1)
				"death":
					if frame in [1, 2]:
						var sx: int = 1 if aim.x >= 0 else -1
						at.x += sx * int((ground_y - y) * (0.08 if frame == 1 else 0.16))
						at.y = ground_y - int((ground_y - y) * (0.86 if frame == 1 else 0.64))
					elif frame >= 3:
						var squash: float = [0.45, 0.30, 0.20][frame - 3]
						at.y = ground_y - int((ground_y - y) * squash)
			if Rect2i(Vector2i.ZERO, cell).has_point(at):
				image.blit_rect(base, Rect2i(x, y, 1, 1), at)
	return image

func _bake_one(source: Image, crops: Array[Rect2i], cell: Vector2i, directions: int, corrupted: bool) -> Dictionary:
	var atlas := Image.create(cell.x * 22, cell.y * directions, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var min_top_pad: int = cell.y
	for direction in range(directions):
		var posed := base_pose(source, crops[direction], cell)
		var base: Image = make_corrupted_base(posed.image) if corrupted else posed.image
		var origin: Vector2i = posed.origin
		min_top_pad = mini(min_top_pad, origin.y)
		var column: int = 0
		for state in COUNTS:
			for frame in range(int(COUNTS[state])):
				var rendered := animate(base, origin, cell, direction, directions, state, frame)
				atlas.blit_rect(rendered, Rect2i(Vector2i.ZERO, cell), Vector2i(column * cell.x, direction * cell.y))
				column += 1
	return {"atlas": atlas, "top_pad": min_top_pad}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/enemies")
	for cfg in ENEMIES:
		var id: String = cfg["id"]
		var source_path: String = "res://assets/enemies/%s-pixelsnapper-source.png" % id
		if not FileAccess.file_exists(source_path):
			printerr("Missing source: " + source_path)
			quit(1)
			return
		var actual_sha: String = FileAccess.get_sha256(source_path).to_lower()
		if actual_sha != String(cfg["sha256"]):
			printerr("SHA256 mismatch for %s: expected %s, got %s" % [source_path, String(cfg["sha256"]), actual_sha])
			quit(1)
			return
		var source := Image.new()
		source.load_png_from_buffer(FileAccess.get_file_as_bytes(source_path))
		var cell: Vector2i = cfg["cell"]
		var directions: int = int(cfg["directions"])
		var crops := find_views(source, directions)

		var normal_res := _bake_one(source, crops, cell, directions, false)
		var normal_path: String = "res://assets/enemies/%s-sheet.png" % id
		var err: int = normal_res["atlas"].save_png(normal_path)

		var corr_res := _bake_one(source, crops, cell, directions, true)
		var corr_path: String = "res://assets/enemies/%s-corrupted-sheet.png" % id
		err |= corr_res["atlas"].save_png(corr_path)

		# Deterministic 1:1 32x32 portrait crop from approved idle0 (view 0) + corrupted variant.
		var front_posed := base_pose(source, crops[0], cell)
		var front_img: Image = front_posed.image
		var front_origin: Vector2i = front_posed.origin
		var px: int = clampi((cell.x - 32) / 2 + int(cfg.get("portrait_x_offset", 0)), 0, cell.x - 32)
		var py: int = clampi(front_origin.y + int(cfg.get("portrait_y_offset", 0)), 0, cell.y - 32)
		var portrait: Image = front_img.get_region(Rect2i(px, py, 32, 32))
		var portrait_path: String = "res://assets/enemies/%s-portrait.png" % id
		err |= portrait.save_png(portrait_path)
		var corr_portrait: Image = make_corrupted_base(portrait)
		var corr_portrait_path: String = "res://assets/enemies/%s-corrupted-portrait.png" % id
		err |= corr_portrait.save_png(corr_portrait_path)

		if err != OK:
			printerr("Failed to save sheets/portraits for " + id)
			quit(1)
			return
		print("BAKED %s: %d-dir x 22 (%dx%d, top_pad=%d, portrait=%d,%d) -> %s + %s" % [
			id.to_upper(), directions, cell.x, cell.y, int(normal_res["top_pad"]), px, py, normal_path, portrait_path
		])
	quit(0)
