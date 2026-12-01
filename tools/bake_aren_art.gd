extends SceneTree
## Deterministic 88-frame 4-direction atlas + 32x32 portrait baker for Aren (Base, Swordmaster, Abyss Swordsman).
## Repacks all three approved Pixel Snapper native sources at 1:1 with zero resampling or repainting of idle0.

const Rig = preload("res://tools/pixel_rig_animator.gd")

const SOURCE = "res://assets/actors/aren-pixelsnapper-source.png"
const SOURCE_SHA256 = "fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1"
const DIAG_SOURCE = "res://assets/actors/aren-diag-pixelsnapper-source.png"
const DIAG_SHA256 = "2a607c5def4cf7c3ef9423f186246eaa4267bcc228efc282af26b2f6eab7e042"
const SWORDMASTER_SOURCE = "res://assets/actors/aren-swordmaster-pixelsnapper-source.png"
const SWORDMASTER_SHA256 = "eb74d7b03211c7ed85c7e7115b75cb1df0515c8aa7920b9000378226368215cd"
const ABYSS_SOURCE = "res://assets/actors/aren-abyss-pixelsnapper-source.png"
const ABYSS_SHA256 = "9c58628d5759aae9ecbb1f7ca992093b65d68a5710d70d6388629a3ab0902721"

const CELL = Vector2i(96, 96)
const CROPS = [Rect2i(16, 6, 55, 83), Rect2i(94, 6, 45, 83), Rect2i(162, 6, 55, 83), Rect2i(239, 6, 46, 83)]
const ORIGINS = [Vector2i(20, 12), Vector2i(26, 12), Vector2i(20, 12), Vector2i(25, 12)]
const WEAPONS = [
	Rect2i(0, 25, 18, 29),   # 0: S
	Rect2i(30, 29, 15, 30),  # 1: E
	Rect2i(39, 25, 16, 29),  # 2: N
	Rect2i(0, 29, 15, 30),   # 3: W
]
const DIAG_WEAPONS = {
	4: Rect2i(13, 36, 26, 30), # 4: SE (left-held sword)
	5: Rect2i(58, 40, 26, 32), # 5: NE (right-held sword)
	6: Rect2i(12, 40, 26, 32), # 6: NW (mirrored NE)
	7: Rect2i(57, 36, 26, 30), # 7: SW (mirrored SE)
}
const COUNTS = {"idle": 4, "move": 6, "attack": 4, "hurt": 2, "death": 6}

static func empty_frame() -> Image:
	var image := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	return image

static func find_four_components(source: Image) -> Array[Dictionary]:
	# 8-connected component segmentation isolates views cleanly even when a trailing
	# headband tail and an adjacent sword tip share an X column vertically without touching.
	var w: int = source.get_width()
	var h: int = source.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var components: Array[Dictionary] = []
	for y in range(h):
		for x in range(w):
			var idx: int = y * w + x
			if seen[idx] != 0 or source.get_pixel(x, y).a <= 0.5:
				continue
			var queue: Array[int] = [idx]
			seen[idx] = 1
			var pixels := PackedInt32Array()
			var min_x: int = x
			var max_x: int = x
			var min_y: int = y
			var max_y: int = y
			var head: int = 0
			while head < queue.size():
				var cur: int = queue[head]
				head += 1
				pixels.append(cur)
				var cx: int = cur % w
				var cy: int = cur / w
				if cx < min_x: min_x = cx
				if cx > max_x: max_x = cx
				if cy < min_y: min_y = cy
				if cy > max_y: max_y = cy
				for dy in range(-1, 2):
					var ny: int = cy + dy
					if ny < 0 or ny >= h: continue
					for dx in range(-1, 2):
						if dx == 0 and dy == 0: continue
						var nx: int = cx + dx
						if nx < 0 or nx >= w: continue
						var ni: int = ny * w + nx
						if seen[ni] == 0 and source.get_pixel(nx, ny).a > 0.5:
							seen[ni] = 1
							queue.append(ni)
			if pixels.size() >= 200:
				components.append({
					"pixels": pixels,
					"rect": Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1),
					"center_x": (min_x + max_x) * 0.5,
				})
	components.sort_custom(func(a, b): return a.center_x < b.center_x)
	return components

static func base_pose_from_component(source: Image, comp: Dictionary) -> Dictionary:
	var w: int = source.get_width()
	var rect: Rect2i = comp.rect
	var frame := empty_frame()
	var ox: int = (CELL.x - rect.size.x) / 2
	var oy: int = maxi(0, (CELL.y - 1) - rect.size.y) # bottom pixel lands on y=94, matching base Aren
	for idx in comp.pixels:
		var sx: int = idx % w
		var sy: int = idx / w
		var tx: int = ox + (sx - rect.position.x)
		var ty: int = oy + (sy - rect.position.y)
		if tx >= 0 and tx < CELL.x and ty >= 0 and ty < CELL.y:
			frame.set_pixel(tx, ty, source.get_pixel(sx, sy))
	return {"image": frame, "origin": Vector2i(ox, oy), "rect": rect}

func base_pose(source: Image, direction: int) -> Image:
	var base := empty_frame()
	base.blit_rect(source, CROPS[direction], ORIGINS[direction])
	return base

func animate(base: Image, direction: int, state: String, frame: int, use_weapon_lunge: bool = false, origin_x: int = 12) -> Image:
	var cfg := {
		"role": "sword",
		"head_ratio": 0.41,
		"leg_height": 13,
		"origin_x": origin_x,
	}
	if use_weapon_lunge and direction >= 0 and direction < WEAPONS.size():
		cfg["weapon_rect"] = Rect2i(WEAPONS[direction].position + ORIGINS[direction], WEAPONS[direction].size)
	elif DIAG_WEAPONS.has(direction):
		cfg["weapon_rect"] = DIAG_WEAPONS[direction]
	return Rig.animate(base, direction, state, frame, cfg)

func _load_verified(path: String, expected_sha256: String) -> Image:
	var actual := FileAccess.get_sha256(path).to_lower()
	if actual != expected_sha256:
		printerr("SHA256 mismatch for %s: expected %s got %s" % [path, expected_sha256, actual])
		return null
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		printerr("Failed to decode PNG: " + path)
		return null
	return img

func _bake_promoted(source_path: String, expected_sha: String, atlas_path: String, portrait_path: String, portrait_offset: Vector2i, label: String) -> int:
	var source := _load_verified(source_path, expected_sha)
	if source == null: return ERR_FILE_CORRUPT
	var components := find_four_components(source)
	if components.size() != 4:
		printerr("%s expected 4 views, found %d" % [label, components.size()])
		return ERR_INVALID_DATA
	var atlas := Image.create(CELL.x * 22, CELL.y * 4, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var front_base: Image
	var front_origin := Vector2i.ZERO
	for direction in range(4):
		var posed := base_pose_from_component(source, components[direction])
		var base: Image = posed.image
		var origin: Vector2i = posed.origin
		if direction == 0:
			front_base = base
			front_origin = origin
		var column: int = 0
		for state in COUNTS:
			for frame in range(COUNTS[state]):
				atlas.blit_rect(animate(base, direction, state, frame, false, origin.x), Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, direction * CELL.y))
				column += 1
	var err: int = atlas.save_png(atlas_path)
	var px: int = clampi((CELL.x - 32) / 2 + portrait_offset.x, 0, CELL.x - 32)
	var py: int = clampi(front_origin.y + portrait_offset.y, 0, CELL.y - 32)
	err |= front_base.get_region(Rect2i(px, py, 32, 32)).save_png(portrait_path)
	print("AREN (%s): 88 %dx%d cells (top_pad=%d, portrait=%d,%d) -> %s & %s" % [label, CELL.x, CELL.y, front_origin.y, px, py, atlas_path, portrait_path])
	return err

func _initialize() -> void:
	var base_source := _load_verified(SOURCE, SOURCE_SHA256)
	if base_source == null:
		quit(1)
		return
	var error: int = OK
	var turnaround := Image.create(384, 96, false, Image.FORMAT_RGBA8)
	turnaround.fill(Color.TRANSPARENT)
	var has_diag: bool = not DIAG_SHA256.is_empty() and FileAccess.file_exists(DIAG_SOURCE)
	var diag_bases: Array[Dictionary] = []
	if has_diag:
		var diag_source := _load_verified(DIAG_SOURCE, DIAG_SHA256)
		if diag_source == null:
			quit(1)
			return
		var comps := find_four_components(diag_source)
		if comps.size() != 2:
			printerr("Aren diagonal source expected 2 views (SE, NE), found %d" % comps.size())
			quit(1)
			return
		var se_posed := base_pose_from_component(diag_source, comps[0])
		var ne_posed := base_pose_from_component(diag_source, comps[1])
		var nw_img: Image = ne_posed.image.duplicate()
		nw_img.flip_x()
		var sw_img: Image = se_posed.image.duplicate()
		sw_img.flip_x()
		diag_bases = [
			{"dir": 4, "image": se_posed.image, "origin_x": se_posed.origin.x},
			{"dir": 5, "image": ne_posed.image, "origin_x": ne_posed.origin.x},
			{"dir": 6, "image": nw_img, "origin_x": CELL.x - ne_posed.origin.x - ne_posed.rect.size.x},
			{"dir": 7, "image": sw_img, "origin_x": CELL.x - se_posed.origin.x - se_posed.rect.size.x},
		]
	var row_count: int = 8 if has_diag else 4
	var base_atlas := Image.create(CELL.x * 22, CELL.y * row_count, false, Image.FORMAT_RGBA8)
	base_atlas.fill(Color.TRANSPARENT)
	for direction in range(4):
		var base := base_pose(base_source, direction)
		turnaround.blit_rect(base, Rect2i(Vector2i.ZERO, CELL), Vector2i(direction * 96, 0))
		var column: int = 0
		for state in COUNTS:
			for frame in range(COUNTS[state]):
				base_atlas.blit_rect(animate(base, direction, state, frame, true, 12), Rect2i(Vector2i.ZERO, CELL), Vector2i(column * 96, direction * 96))
				column += 1
	for entry in diag_bases:
		var d: int = entry.dir
		var d_base: Image = entry.image
		var column: int = 0
		for state in COUNTS:
			for frame in range(COUNTS[state]):
				base_atlas.blit_rect(animate(d_base, d, state, frame, false, entry.origin_x), Rect2i(Vector2i.ZERO, CELL), Vector2i(column * 96, d * 96))
				column += 1
	error |= base_atlas.save_png("res://assets/actors/aren-atlas.png")
	error |= base_pose(base_source, 0).get_region(Rect2i(32, 16, 32, 32)).save_png("res://assets/actors/aren-portrait.png")
	error |= _bake_promoted(SWORDMASTER_SOURCE, SWORDMASTER_SHA256, "res://assets/actors/aren-dual-atlas.png", "res://assets/actors/aren-swordmaster-portrait.png", Vector2i(0, 6), "swordmaster")
	error |= _bake_promoted(ABYSS_SOURCE, ABYSS_SHA256, "res://assets/actors/aren-long-atlas.png", "res://assets/actors/aren-abyss-portrait.png", Vector2i(7, 6), "abyss_swordsman")
	DirAccess.make_dir_recursive_absolute("res://docs/validation/aren-redesign-20261127")
	turnaround.resize(768, 192, Image.INTERPOLATE_NEAREST)
	error |= turnaround.save_png("res://docs/validation/aren-redesign-20261127/turnaround.png")
	print("AREN ART: base %d-dir (%d frames) + two 88-frame promoted 96px atlases + three 32px portraits; error=%d" % [row_count, row_count * 22, error])
	quit(error)
