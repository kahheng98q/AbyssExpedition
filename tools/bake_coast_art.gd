extends SceneTree
# Deterministic stage baker: composes assets/world/coast-0.png and coast-100.png (960x540)
# directly from the approved Sprite Fusion Pixel Snapper modular coastal tileset
# (assets/world/coast-tiles-pixelsnapper-source.png) at 1:1 native texel density.

const SOURCE_PATH := "res://assets/world/coast-tiles-pixelsnapper-source.png"
const W := 960
const H := 540

# Exact measured tile bounding boxes from coast-tiles-pixelsnapper-source.png (146x98)
const RECT_TURF_PEBBLE := Rect2i(9, 8, 32, 28)
const RECT_TURF_MOSS := Rect2i(58, 8, 31, 28)
const RECT_FLAGSTONE := Rect2i(99, 3, 43, 40)
const RECT_CRACKED_MOSS := Rect2i(3, 47, 45, 47)
const RECT_PLINTH := Rect2i(99, 47, 43, 47)
const RECT_TOP_COPING := Rect2i(102, 48, 37, 10)
const RECT_SIDE_COPING := Rect2i(100, 56, 10, 28)
const RECT_STONE_FRAG := Rect2i(5, 49, 20, 18)

# Palette anchors from the snapped sheet (muted ground tones so dark-outlined actors pop)
const COL_EARTH_BASE := Color("2d4044")
const COL_EARTH_MID := Color("26373d")
const COL_EARTH_DARK := Color("1b2c33")
const COL_MORTAR_SOFT := Color("161f2a")
const COL_STONE_DARK := Color("26373d")
const COL_STONE_MID := Color("364647")
const COL_STONE_FACE := Color("49595a")
const COL_STONE_HI := Color("647676")
const COL_STONE_RIM := Color("748486")
const COL_WATER_DEEP := Color("223e46")
const COL_WATER_MID := Color("304f55")
const COL_WATER_LIGHT := Color("385a61")
const COL_WATER_FOAM := Color("436a70")

# Corruption palette (muted plum-violet ground shift, preserving semantic combat colors)
const COL_CORR_EARTH := Color("1e1b2c")
const COL_CORR_WATER_DEEP := Color("241b35")
const COL_CORR_WATER_MID := Color("322646")
const COL_CORR_WATER_LIGHT := Color("3f3056")
const COL_CORR_WATER_FOAM := Color("624b80")
const COL_CORR_VEIN_DARK := Color("4c336b")
const COL_CORR_VEIN_MID := Color("6f4b96")
const COL_CORR_RUNE_CORE := Color("b076e8")
const COL_CORR_RUNE_HALO := Color("794da6")

func _initialize() -> void:
	call_deferred("bake")

func hash2(x: int, y: int) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (x * y * 83492791)
	return absi(h)

func shore_y(x: int) -> int:
	var sx: int = int(x / 6) * 6
	return 368 + int(sin(sx * 0.0115) * 24.0) + int(cos(sx * 0.025) * 12.0)

func is_white(c: Color) -> bool:
	return c.r > 0.94 and c.g > 0.94 and c.b > 0.94

func is_harsh_black(c: Color) -> bool:
	return c.r < 0.06 and c.g < 0.08 and c.b < 0.14

func is_close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.035 and absf(a.g - b.g) < 0.035 and absf(a.b - b.b) < 0.035

func remap_floor_color(c: Color, soften_black: bool, corrupted: bool) -> Color:
	var out := c
	if soften_black and is_harsh_black(out):
		out = COL_MORTAR_SOFT
	if corrupted:
		if is_close(out, COL_WATER_DEEP): return COL_CORR_WATER_DEEP
		if is_close(out, COL_WATER_MID): return COL_CORR_WATER_MID
		if is_close(out, COL_WATER_LIGHT): return COL_CORR_WATER_LIGHT
		if is_close(out, COL_WATER_FOAM): return COL_CORR_WATER_FOAM
		out = out.lerp(COL_CORR_EARTH, 0.16)
	return out

func blit_tile(dst: Image, src: Image, src_rect: Rect2i, dx: int, dy: int, flip_x: bool, soften_black: bool, corrupted: bool, skip_dark_earth: bool = false, clip_below_shore: bool = false, clip_above_shore: bool = false, water_tint: float = 0.0) -> void:
	for sy in range(src_rect.size.y):
		var ty := dy + sy
		if ty < 0 or ty >= H: continue
		for sx in range(src_rect.size.x):
			var tx := dx + sx
			if tx < 0 or tx >= W: continue
			if clip_below_shore and ty < shore_y(tx): continue
			if clip_above_shore and ty >= shore_y(tx): continue
			var px := src_rect.position.x + (src_rect.size.x - 1 - sx if flip_x else sx)
			var py := src_rect.position.y + sy
			var c := src.get_pixel(px, py)
			if is_white(c) or c.a < 0.5: continue
			if skip_dark_earth and is_close(c, COL_EARTH_DARK): continue
			var mapped := remap_floor_color(c, soften_black, corrupted)
			if water_tint > 0.0:
				var wt := COL_CORR_WATER_MID if corrupted else COL_WATER_MID
				mapped = mapped.lerp(wt, water_tint)
			dst.set_pixel(tx, ty, mapped)

func draw_sanctuary_compass(img: Image, cx: int, cy: int, corrupted: bool) -> void:
	var groove := COL_MORTAR_SOFT
	var face := COL_STONE_FACE.lerp(COL_CORR_EARTH, 0.14) if corrupted else COL_STONE_FACE
	var dark := COL_STONE_DARK.lerp(COL_CORR_EARTH, 0.14) if corrupted else COL_STONE_DARK
	var hi := COL_STONE_HI.lerp(COL_CORR_EARTH, 0.10) if corrupted else COL_STONE_HI
	var rune_col := COL_CORR_RUNE_CORE if corrupted else COL_STONE_RIM
	var rune_halo := COL_CORR_RUNE_HALO if corrupted else COL_STONE_MID

	for y in range(cy - 70, cy + 71):
		for x in range(cx - 70, cx + 71):
			var v := Vector2(x - cx, y - cy)
			var d := v.length()
			if d >= 51.0 and d <= 67.0:
				var ang := atan2(v.y, v.x)
				var sector := int(floor((ang + PI) / (TAU / 16.0)))
				var edge_angle := absf(fmod(ang + PI, TAU / 16.0) - (TAU / 32.0))
				if d <= 52.5 or d >= 65.5:
					img.set_pixel(x, y, groove)
				elif edge_angle > (TAU / 32.0) - 0.032:
					img.set_pixel(x, y, COL_CORR_VEIN_MID if (corrupted and (sector % 2 == 0)) else groove)
				else:
					var lit := (v.x + v.y) < 0.0
					var c := face if (sector % 2 == 0) else dark.lerp(face, 0.5)
					if lit and d > 53.0 and d < 56.0: c = hi
					elif not lit and d > 62.5 and d < 65.5: c = dark
					img.set_pixel(x, y, c)
			elif d >= 24.0 and d <= 27.5:
				img.set_pixel(x, y, rune_halo if (d >= 25.0 and d <= 26.5) else groove)

	for i in range(8):
		var ang := i * TAU / 8.0
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var is_cardinal := (i % 2 == 0)
		var r0 := 48.0 if is_cardinal else 53.0
		var r1 := 69.0 if is_cardinal else 64.0
		var half_w := 2.5 if is_cardinal else 1.5
		for step in range(int(r0), int(r1) + 1):
			for w in range(-int(ceil(half_w)), int(ceil(half_w)) + 1):
				var p := (Vector2(cx, cy) + dir * float(step) + perp * float(w)).round()
				var px := int(p.x)
				var py := int(p.y)
				if px < 0 or px >= W or py < 0 or py >= H: continue
				if absf(float(w)) >= half_w or step == int(r0) or step == int(r1):
					img.set_pixel(px, py, groove)
				elif absf(float(w)) <= 0.6 and step > int(r0) + 2 and step < int(r1) - 2:
					img.set_pixel(px, py, rune_col)
				else:
					img.set_pixel(px, py, rune_halo if corrupted else hi)

func draw_plinth_rune(img: Image, cx: int, cy: int, corrupted: bool) -> void:
	var groove := COL_MORTAR_SOFT
	var glyph := COL_CORR_RUNE_CORE if corrupted else COL_STONE_HI
	var halo := COL_CORR_RUNE_HALO if corrupted else COL_STONE_MID
	for dy in range(-6, 7):
		for dx in range(-9, 10):
			var dist := absf(float(dx)) / 8.0 + absf(float(dy)) / 5.0
			var px := cx + dx
			var py := cy + dy
			if px < 0 or px >= W or py < 0 or py >= H: continue
			if dist <= 1.05 and dist >= 0.72:
				img.set_pixel(px, py, groove)
			elif dist < 0.72 and dist >= 0.45:
				img.set_pixel(px, py, halo)
	for dy in range(-3, 4):
		img.set_pixel(cx, cy + dy, glyph)
		if corrupted and abs(dy) <= 2:
			img.set_pixel(cx - 1, cy + dy, halo)
			img.set_pixel(cx + 1, cy + dy, halo)

func draw_corruption_veins(img: Image) -> void:
	var seeds := [
		Vector2i(480, 270),
		Vector2i(412, 270), Vector2i(548, 270),
		Vector2i(480, 340), Vector2i(460, 360), Vector2i(505, 355),
		Vector2i(224, 174), Vector2i(736, 404), Vector2i(788, 150), Vector2i(168, 428),
		Vector2i(310, 360), Vector2i(640, 368), Vector2i(210, 385), Vector2i(760, 358),
	]
	for s_idx in range(seeds.size()):
		var origin: Vector2i = seeds[s_idx]
		for branch in range(3):
			var pos := Vector2(origin)
			var ang := float((s_idx * 97 + branch * 131) % 360) * PI / 180.0
			var length := 18 + ((s_idx * 17 + branch * 11) % 24)
			for step in range(length):
				var px := int(round(pos.x))
				var py := int(round(pos.y))
				if px >= 14 and px < W - 14 and py >= 14 and py < H - 14:
					var cur := img.get_pixel(px, py)
					if cur.b < 0.7:
						img.set_pixel(px, py, COL_CORR_VEIN_MID if (step < length / 2) else COL_CORR_VEIN_DARK)
				ang += float(((hash2(px, py) % 7) - 3)) * 0.14
				pos += Vector2(cos(ang), sin(ang))

func draw_perimeter_wall(img: Image, src: Image, corrupted: bool) -> void:
	for x in range(0, W, 36):
		blit_tile(img, src, RECT_TOP_COPING, x, 1, ((x / 36) % 2 == 1), true, corrupted)
		blit_tile(img, src, RECT_TOP_COPING, x, H - 12, ((x / 36) % 2 == 0), true, corrupted)
	for y in range(10, H - 10, 26):
		blit_tile(img, src, RECT_SIDE_COPING, 1, y, false, true, corrupted)
		blit_tile(img, src, RECT_SIDE_COPING, W - 11, y, true, true, corrupted)
	var edge := COL_MORTAR_SOFT
	for x in range(W):
		img.set_pixel(x, 0, edge)
		img.set_pixel(x, H - 1, edge)
	for y in range(H):
		img.set_pixel(0, y, edge)
		img.set_pixel(W - 1, y, edge)

func compose_stage(src: Image, corrupted: bool) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var base_earth := COL_EARTH_BASE.lerp(COL_CORR_EARTH, 0.16) if corrupted else COL_EARTH_BASE
	var dapple_earth := COL_EARTH_MID.lerp(COL_CORR_EARTH, 0.16) if corrupted else COL_EARTH_MID
	img.fill(base_earth)

	# 1. Seamless organic damp coastal slate-earth dappling + inner pebble/moss stamps
	for y in range(0, H):
		for x in range(0, W):
			if y >= shore_y(x): continue
			var bx := int(x / 4)
			var by := int(y / 4)
			var n := sin(float(bx) * 0.27 + cos(float(by) * 0.21)) + cos(float(by) * 0.31 - float(bx) * 0.13)
			if n > 0.72:
				img.set_pixel(x, y, dapple_earth)

	for gy in range(-4, H, 32):
		for gx in range(-4, W, 36):
			var h := hash2(gx + 13, gy + 29)
			var ox := (h % 13) - 6
			var oy := ((h / 13) % 11) - 5
			var use_moss := (h % 100) < 46
			var flip_x := ((h / 7) % 2) == 1
			var rect := RECT_TURF_MOSS if use_moss else RECT_TURF_PEBBLE
			blit_tile(img, src, rect, gx + ox, gy + oy, flip_x, true, corrupted, true, false, true)

	# 2. Southern shallow tidal shelf: depth-shaded coastal brine + crisp pixel-art wave ripples
	var w_shallow := COL_CORR_WATER_LIGHT if corrupted else COL_WATER_LIGHT
	var w_mid := COL_CORR_WATER_MID if corrupted else COL_WATER_MID
	var w_deep := COL_CORR_WATER_DEEP if corrupted else COL_WATER_DEEP
	var w_foam := COL_CORR_WATER_FOAM if corrupted else COL_WATER_FOAM
	var w_hi := COL_CORR_VEIN_MID if corrupted else COL_STONE_HI
	for y in range(320, H):
		for x in range(0, W):
			var sy := shore_y(x)
			if y < sy: continue
			var depth := y - sy
			var wave_jitter := int(sin(float(x) * 0.045 + float(y) * 0.08) * 3.0)
			if depth + wave_jitter < 24:
				img.set_pixel(x, y, w_shallow)
			elif depth + wave_jitter < 72:
				img.set_pixel(x, y, w_mid)
			else:
				img.set_pixel(x, y, w_deep)

	for wy in range(345, H - 14, 16):
		for wx in range(16, W - 24, 34):
			var h := hash2(wx * 5 + 3, wy * 11 + 7)
			var ox := wx + (h % 17) - 8
			var oy := wy + ((h / 17) % 7) - 3
			if oy < shore_y(ox) + 8: continue
			var rlen := 8 + (h % 12)
			var ripple_col := w_foam if (oy < shore_y(ox) + 46) else w_shallow
			for rx in range(rlen):
				if ox + rx >= W - 12: break
				img.set_pixel(ox + rx, oy, ripple_col)
				if rx > 2 and rx < rlen - 3 and (h % 3 == 0):
					img.set_pixel(ox + rx, oy + 1, w_mid if oy >= shore_y(ox) + 46 else w_shallow)

	var wet_edge := COL_MORTAR_SOFT
	for x in range(0, W):
		var sy := shore_y(x)
		if sy >= 2 and sy < H - 3:
			img.set_pixel(x, sy - 2, dapple_earth)
			img.set_pixel(x, sy - 1, wet_edge)
			img.set_pixel(x, sy, w_foam)
			if (hash2(x, sy) % 5) < 3:
				img.set_pixel(x, sy + 1, w_foam)
			if (hash2(x + 7, sy) % 13) == 0:
				img.set_pixel(x, sy + 1, w_hi)

	# 3. Sweeping imperial stone causeway + central plaza + sunken southern pier
	var step_x := 40
	var step_y := 38
	for row in range(2, 13):
		for col in range(1, 23):
			var px := col * step_x + (row % 2) * 16 - 10
			var py := row * step_y + 12
			var cx := px + 20
			var cy := py + 18
			var path_y := 268.0 + sin(float(cx) * 0.0075) * 34.0
			var in_ew := absf(float(cy) - path_y) < 62.0 and cx > 68 and cx < W - 68
			var in_plaza := Vector2(cx - 480, cy - 270).length() < 96.0
			var in_south_pier := absf(float(cx) - 480.0) < 58.0 and cy > 260 and cy < 476
			if not (in_ew or in_plaza or in_south_pier): continue
			var h := hash2(col * 31 + 5, row * 47 + 11)
			var edge_dist := absf(float(cy) - path_y)
			if not in_plaza and not in_south_pier and edge_dist > 44.0 and (h % 100) < 42: continue
			if in_south_pier and cy > 430 and (h % 100) < 35: continue
			var use_cracked := (h % 100) < 38
			var flip_x := ((h / 7) % 2) == 1
			var rect := RECT_CRACKED_MOSS if use_cracked else RECT_FLAGSTONE
			var submerged := cy > shore_y(cx) + 4
			blit_tile(img, src, rect, px, py, flip_x, true, corrupted, false, false, false, 0.35 if submerged else 0.0)

	# 4. Central inlaid sanctuary compass at (480, 270)
	draw_sanctuary_compass(img, 480, 270, corrupted)

	# 5. Four low-profile walkable weathered stone ruin plinths
	var plinth_centers := [
		Vector2i(224, 152),
		Vector2i(736, 384),
		Vector2i(788, 128),
		Vector2i(168, 408),
	]
	for p: Vector2i in plinth_centers:
		var submerged: bool = p.y > shore_y(p.x) + 6
		blit_tile(img, src, RECT_PLINTH, p.x - 21, p.y - 23, false, true, corrupted, false, false, false, 0.25 if submerged else 0.0)
		draw_plinth_rune(img, p.x, p.y - 3, corrupted)

	# 6. Low-profile fallen cracked stone fragments (walkable ground dressing)
	for fp: Vector2i in [Vector2i(316, 134), Vector2i(628, 148), Vector2i(310, 326), Vector2i(668, 314), Vector2i(118, 224), Vector2i(836, 250)]:
		blit_tile(img, src, RECT_STONE_FRAG, fp.x, fp.y, (fp.x % 2 == 0), true, corrupted)

	# 7. Abyssal corruption creeping veins (100% state)
	if corrupted:
		draw_corruption_veins(img)

	# 8. Weathered stone perimeter border framing the 960x540 bounds
	draw_perimeter_wall(img, src, corrupted)
	return img

func bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/world"))
	var src := Image.load_from_file(ProjectSettings.globalize_path(SOURCE_PATH))
	if src == null:
		printerr("BAKE_FAIL missing source: ", SOURCE_PATH)
		quit(1)
		return
	for corruption_value in [0, 100]:
		var stage := compose_stage(src, corruption_value == 100)
		var out_path := "res://assets/world/coast-%d.png" % corruption_value
		var result := stage.save_png(ProjectSettings.globalize_path(out_path))
		print("BAKE coast=", corruption_value, " size=", stage.get_size(), " save=", result)
		if result != OK:
			quit(1)
			return
	quit(0)
