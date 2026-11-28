extends SceneTree
## Deterministic 88-frame 4-direction atlas + 32x32 portrait baker for Lia, Milo, Sera, Brann, and Nyra.
## Repacks the approved Pixel Snapper native pixels at 1:1 with zero resampling or repainting of idle0.

const COUNTS := {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}

const HEROES := [
	{
		"id": "lia",
		"sha256": "a5ad4e6e814a9cf45333d5feddcca88120a290b54b78b6c4d81518fbb6e542d7",
		"cell": Vector2i(96, 96),
		"portrait_y_offset": 14,
	},
	{
		"id": "milo",
		"sha256": "b7199fe3086ad511b98319be4ce2f4b623c598c46fbd58d3bf5d90aa84cfca73",
		"cell": Vector2i(112, 112),
		"portrait_y_offset": 18,
	},
	{
		"id": "sera",
		"sha256": "7fe174fc1bc7afe0a42dd999e8d90e24dcbaca704ed0a83995a11f9bfe102edd",
		"cell": Vector2i(112, 120),
		"portrait_y_offset": 30,
	},
	{
		"id": "brann",
		"sha256": "fb0f4253a398d1bb9f5ca7d7e2c400e10837d4b171f52c9e0c6da594d0020f8d",
		"cell": Vector2i(112, 112),
		"portrait_y_offset": 14,
	},
	{
		"id": "nyra",
		"sha256": "15ca441ac644191bfcee756c5e95458065444f8ce477adf1809ab3ccd268409a",
		"cell": Vector2i(112, 112),
		"portrait_y_offset": 10,
	},
]

func find_four_views(source: Image) -> Array[Rect2i]:
	var w := source.get_width()
	var h := source.get_height()
	var col_has := PackedByteArray()
	col_has.resize(w)
	for x in w:
		for y in h:
			if source.get_pixel(x, y).a > 0.5:
				col_has[x] = 1
				break
	var spans: Array[Vector2i] = []
	var in_span := false
	var start_x := 0
	for x in w:
		if col_has[x] == 1 and not in_span:
			in_span = true
			start_x = x
		elif col_has[x] == 0 and in_span:
			in_span = false
			if x - start_x >= 16:
				spans.append(Vector2i(start_x, x - 1))
	if in_span and w - start_x >= 16:
		spans.append(Vector2i(start_x, w - 1))
	if spans.size() != 4:
		# Fallback: split equally into 4 quarters if two views touch by 1px.
		spans.clear()
		var q := w / 4
		for i in 4:
			spans.append(Vector2i(i * q, (i + 1) * q - 1 if i < 3 else w - 1))
	var rects: Array[Rect2i] = []
	for span in spans:
		var min_y := h
		var max_y := -1
		var min_x := span.y
		var max_x := span.x
		for y in h:
			for x in range(span.x, span.y + 1):
				if source.get_pixel(x, y).a > 0.5:
					min_y = mini(min_y, y)
					max_y = maxi(max_y, y)
					min_x = mini(min_x, x)
					max_x = maxi(max_x, x)
		rects.append(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))
	return rects

func base_pose(source: Image, crop: Rect2i, cell: Vector2i) -> Dictionary:
	var image := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var ox: int = (cell.x - crop.size.x) / 2
	var oy: int = maxi(0, (cell.y - 2) - crop.size.y)
	image.blit_rect(source, crop, Vector2i(ox, oy))
	return {"image": image, "origin": Vector2i(ox, oy)}

func animate(base: Image, origin: Vector2i, cell: Vector2i, direction: int, state: String, frame: int) -> Image:
	if state == "idle" and frame == 0:
		return base.duplicate()
	var image := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var aim: Vector2i = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT][direction]
	var foot_line: int = cell.y - 13
	var ground_y: int = cell.y - 2
	var mid_x: int = cell.x / 2
	for y in range(cell.y):
		for x in range(cell.x):
			var color := base.get_pixel(x, y)
			if color.a == 0: continue
			var at := Vector2i(x, y)
			match state:
				"idle":
					if y < foot_line: at.y += [0, 1, 1, 0][frame]
					if y >= foot_line - 18 and y < foot_line and x >= mid_x - 18 and x < mid_x + 18:
						at.x += [0, 1, 0, -1][frame]
				"move":
					if y >= foot_line + 1:
						at.y -= ([0, 1, 2, 0, 0, 0] if x < mid_x else [0, 0, 0, 0, 1, 2])[frame]
					elif y < foot_line - 6:
						at.y += [0, 1, 0, 0, 1, 0][frame]
					if y >= foot_line - 18 and y < foot_line + 1 and x >= mid_x - 18 and x < mid_x + 18:
						at.x += [0, 1, 2, 0, -1, -2][frame]
				"attack":
					if y < foot_line:
						at += aim * [-1, -2, 3, 1][frame]
				"hurt":
					if y < foot_line + 1:
						at -= aim * (3 if frame == 0 else 1)
				"death":
					if frame in [1, 2]:
						at.x += int((ground_y - y) * (0.07 if frame == 1 else 0.13))
						at.y = ground_y - int((ground_y - y) * (0.88 if frame == 1 else 0.68))
					elif frame >= 3:
						at.x = 5 + ground_y - y
						at.y = ground_y - int((x - origin.x) * [0.75, 0.6, 0.45][frame - 3])
			if Rect2i(Vector2i.ZERO, cell).has_point(at):
				image.blit_rect(base, Rect2i(x, y, 1, 1), at)
	return image

func _initialize() -> void:
	for cfg in HEROES:
		var id: String = cfg.id
		var source_path := "res://assets/actors/%s-pixelsnapper-source.png" % id
		if FileAccess.get_sha256(source_path).to_lower() != cfg.sha256:
			printerr("SHA256 mismatch for " + source_path + ": got " + FileAccess.get_sha256(source_path))
			quit(1)
			return
		var source := Image.new()
		source.load_png_from_buffer(FileAccess.get_file_as_bytes(source_path))
		var cell: Vector2i = cfg.cell
		var crops := find_four_views(source)
		var atlas := Image.create(cell.x * 22, cell.y * 4, false, Image.FORMAT_RGBA8)
		atlas.fill(Color.TRANSPARENT)
		var front_base: Image
		var front_origin: Vector2i
		for direction in range(4):
			var posed := base_pose(source, crops[direction], cell)
			var base: Image = posed.image
			var origin: Vector2i = posed.origin
			if direction == 0:
				front_base = base
				front_origin = origin
			var column := 0
			for state in COUNTS:
				for frame in range(COUNTS[state]):
					var rendered := animate(base, origin, cell, direction, state, frame)
					atlas.blit_rect(rendered, Rect2i(Vector2i.ZERO, cell), Vector2i(column * cell.x, direction * cell.y))
					column += 1
		var atlas_path := "res://assets/actors/%s-atlas.png" % id
		var err := atlas.save_png(atlas_path)
		# Extract crisp 32x32 head/upper-body portrait centered horizontally on the front view.
		var px: int = clampi((cell.x - 32) / 2, 0, cell.x - 32)
		var py: int = clampi(front_origin.y + int(cfg.portrait_y_offset), 0, cell.y - 32)
		var portrait := front_base.get_region(Rect2i(px, py, 32, 32))
		var portrait_path := "res://assets/actors/%s-portrait.png" % id
		err |= portrait.save_png(portrait_path)
		if err != OK:
			printerr("Failed to save outputs for " + id)
			quit(1)
			return
		print("BAKED %s: 88 %dx%d cells (top_pad=%d, portrait=%d,%d) -> %s" % [id.to_upper(), cell.x, cell.y, front_origin.y, px, py, atlas_path])
		if id == "brann":
			var dual_err := _bake_brann_variant(source, crops, cell, "dual")
			var long_err := _bake_brann_variant(source, crops, cell, "long")
			if dual_err != OK or long_err != OK:
				printerr("Failed to save Brann promotion variants")
				quit(1)
				return
	quit(0)

func _brann_variant_pose(base: Image, direction: int, variant: String) -> Image:
	var out: Image = base.duplicate()
	var w: int = out.get_width()
	var h: int = out.get_height()
	if variant == "dual":
		# Add a golden-hilted secondary off-hand blade on the opposite side of Brann's main sword.
		var bx: int = 86 if direction == 0 else (24 if direction == 2 else (78 if direction == 1 else 30))
		var by: int = 34
		for dy in range(30):
			var px := bx + (1 if dy < 10 else 0)
			if px >= 1 and px < w - 1 and by + dy >= 1 and by + dy < h - 1:
				out.set_pixel(px - 1, by + dy, Color("070d14"))
				out.set_pixel(px + 2, by + dy, Color("070d14"))
				out.set_pixel(px, by + dy, Color("f2e8cf") if dy < 24 else Color("d9b876"))
				out.set_pixel(px + 1, by + dy, Color("b9c8d0") if dy < 24 else Color("9a7943"))
		# Crossguard
		for gx in range(-3, 5):
			if bx + gx >= 0 and bx + gx < w:
				out.set_pixel(bx + gx, by + 23, Color("d9b876"))
				out.set_pixel(bx + gx, by + 24, Color("070d14"))
	elif variant == "long":
		# Extend Brann's main sword upward by 10px with a subtle abyssal-violet rune edge.
		var tip_x: int = 26 if direction == 0 else (84 if direction == 2 else (86 if direction == 1 else 24))
		var top_y: int = 18
		for dy in range(18):
			var px := tip_x
			if px >= 1 and px < w - 2 and top_y + dy >= 1 and top_y + dy < h - 1:
				out.set_pixel(px - 1, top_y + dy, Color("070d14"))
				out.set_pixel(px, top_y + dy, Color("dfc8fa") if dy < 8 else Color("a57ae0"))
				out.set_pixel(px + 1, top_y + dy, Color("e6eef2"))
				out.set_pixel(px + 2, top_y + dy, Color("070d14"))
	return out

func _bake_brann_variant(source: Image, crops: Array[Rect2i], cell: Vector2i, variant: String) -> int:
	var atlas := Image.create(cell.x * 22, cell.y * 4, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for direction in range(4):
		var posed := base_pose(source, crops[direction], cell)
		var base := _brann_variant_pose(posed.image, direction, variant)
		var origin: Vector2i = posed.origin
		var column := 0
		for state in COUNTS:
			for frame in range(COUNTS[state]):
				var rendered := animate(base, origin, cell, direction, state, frame)
				atlas.blit_rect(rendered, Rect2i(Vector2i.ZERO, cell), Vector2i(column * cell.x, direction * cell.y))
				column += 1
	var out_path := "res://assets/actors/brann-%s-atlas.png" % variant
	var err := atlas.save_png(out_path)
	print("BAKED BRANN (%s): 88 %dx%d cells -> %s" % [variant, cell.x, cell.y, out_path])
	return err
