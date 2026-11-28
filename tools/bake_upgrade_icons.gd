extends SceneTree

# Deterministic upgrade icon & medallion baker for Abyss Expedition.
# Verifies untouched Sprite Fusion Pixel Snapper native sources by SHA256,
# packs 1:1 pixel-identical 40x40 card icons + silhouette-preserving 16x16 HUD mini-icons,
# and bakes binary-alpha 54x54 ornate medallions and 20x16 beveled keycap sockets.

const OUT_DIR := "res://assets/ui/upgrades"
const SRC_A := "res://assets/ui/upgrades/upgrade-icons-a-pixelsnapper-source.png"
const SRC_B := "res://assets/ui/upgrades/upgrade-icons-b-pixelsnapper-source.png"
const EXPECTED_SHA_A := "69f137cab5640825798a94f31b2e09283ad3d0dfdadab706b96ac6adc0175926"
const EXPECTED_SHA_B := "f7b39bf693a4a8b641e5d40383b6ca6631eaa516ebe38f0be10d080e5d3e9cd6"

const TRANSPARENT := Color(0, 0, 0, 0)
const OUTLINE := Color("070d14")
const SLATE_WELL := Color("0b151e")
const SLATE_EDGE := Color("3d5662")
const GOLD_DARK := Color("5c4426")
const GOLD_MID := Color("9a7943")
const GOLD_BRIGHT := Color("d9b876")
const GOLD_PALE := Color("f5e8c8")

# Canonical order matching ContentCatalog.UPGRADES & ProgressionStyle.UPGRADE_ICON_ORDER.
const UPGRADES := [
	{"id": "might", "sheet": "a", "r": 0, "c": 0},
	{"id": "quick_hands", "sheet": "a", "r": 0, "c": 1},
	{"id": "reach", "sheet": "a", "r": 0, "c": 2},
	{"id": "echo_strike", "sheet": "a", "r": 1, "c": 0},
	{"id": "ironhide", "sheet": "b", "r": 0, "c": 0},
	{"id": "vitality", "sheet": "b", "r": 0, "c": 1},
	{"id": "swift_boots", "sheet": "b", "r": 1, "c": 0},
	{"id": "magnet", "sheet": "b", "r": 1, "c": 1},
	{"id": "force", "sheet": "a", "r": 1, "c": 1},
	{"id": "ember_touch", "sheet": "a", "r": 1, "c": 2},
	{"id": "frost_mark", "sheet": "b", "r": 1, "c": 2},
	{"id": "battle_mend", "sheet": "b", "r": 0, "c": 2},
]

func _initialize() -> void:
	var out_abs := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)
	verify_sha256(SRC_A, EXPECTED_SHA_A)
	verify_sha256(SRC_B, EXPECTED_SHA_B)

	var sheet_a := Image.load_from_file(ProjectSettings.globalize_path(SRC_A))
	var sheet_b := Image.load_from_file(ProjectSettings.globalize_path(SRC_B))
	if sheet_a == null or sheet_b == null:
		printerr("FAIL: unable to load Pixel Snapper upgrade icon sources")
		quit(1)
		return
	sheet_a.convert(Image.FORMAT_RGBA8)
	sheet_b.convert(Image.FORMAT_RGBA8)

	var atlas40 := new_canvas(40 * UPGRADES.size(), 40)
	var atlas16 := new_canvas(16 * UPGRADES.size(), 16)
	for i in UPGRADES.size():
		var u: Dictionary = UPGRADES[i]
		var src: Image = sheet_a if String(u.sheet) == "a" else sheet_b
		var crop := extract_cell_tight(src, int(u.r), int(u.c))
		if crop.get_width() > 40 or crop.get_height() > 40:
			printerr("FAIL: icon %s exceeds 40x40 (%dx%d)" % [u.id, crop.get_width(), crop.get_height()])
			quit(1)
			return
		var ox := (40 - crop.get_width()) / 2
		var oy := (40 - crop.get_height()) / 2
		blit_binary(atlas40, crop, i * 40 + ox, oy)
		var mini := make_mini_16(crop)
		blit_binary(atlas16, mini, i * 16, 0)

	save_and_audit(atlas40, "upgrade_icons_40.png")
	save_and_audit(atlas16, "upgrade_icons_16.png")
	save_and_audit(bake_medallion(false), "medallion_normal.png")
	save_and_audit(bake_medallion(true), "medallion_focus.png")
	save_and_audit(bake_medallion_ring(), "medallion_ring.png")
	save_and_audit(bake_keycap(), "keycap_badge.png")
	print("UPGRADE_ICONS_BAKED: 6 assets -> " + OUT_DIR)
	quit(0)

func verify_sha256(res_path: String, expected: String) -> void:
	var abs_path := ProjectSettings.globalize_path(res_path)
	var bytes := FileAccess.get_file_as_bytes(abs_path)
	if bytes.is_empty():
		printerr("FAIL: missing source " + res_path)
		quit(1)
		return
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var actual := ctx.finish().hex_encode().to_lower()
	if actual != expected:
		printerr("FAIL: SHA256 mismatch for %s: got %s expected %s" % [res_path, actual, expected])
		quit(1)

func new_canvas(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(TRANSPARENT)
	return img

func put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func fill_rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			put(img, px, py, c)

func stroke_rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for px in range(x, x + w):
		put(img, px, y, c)
		put(img, px, y + h - 1, c)
	for py in range(y, y + h):
		put(img, x, py, c)
		put(img, x + w - 1, py, c)

func blit_binary(dst: Image, src: Image, ox: int, oy: int) -> void:
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			if roundi(c.a * 255.0) >= 128:
				put(dst, ox + x, oy + y, Color(c.r, c.g, c.b, 1.0))

func extract_cell_tight(sheet: Image, row: int, col: int) -> Image:
	var w := sheet.get_width()
	var h := sheet.get_height()
	var x0 := int(col * w / 3.0)
	var x1 := int((col + 1) * w / 3.0)
	var y0 := int(row * h / 2.0)
	var y1 := int((row + 1) * h / 2.0)
	var minx := x1; var maxx := x0; var miny := y1; var maxy := y0
	for y in range(y0, y1):
		for x in range(x0, x1):
			if roundi(sheet.get_pixel(x, y).a * 255.0) >= 128:
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
	var out := new_canvas(maxx - minx + 1, maxy - miny + 1)
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var c := sheet.get_pixel(x, y)
			if roundi(c.a * 255.0) >= 128:
				out.set_pixel(x - minx, y - miny, Color(c.r, c.g, c.b, 1.0))
	return out

func make_mini_16(crop: Image) -> Image:
	var cw := crop.get_width()
	var ch := crop.get_height()
	var scale := 14.0 / maxf(float(cw), float(ch))
	var tw := clampi(roundi(cw * scale), 1, 14)
	var th := clampi(roundi(ch * scale), 1, 14)
	var ox := (16 - tw) / 2
	var oy := (16 - th) / 2
	var out := new_canvas(16, 16)
	var mask := PackedByteArray()
	mask.resize(16 * 16)

	for dy in th:
		for dx in tw:
			var sx0 := int(floor(dx * float(cw) / float(tw)))
			var sx1 := maxi(sx0 + 1, int(ceil((dx + 1) * float(cw) / float(tw))))
			var sy0 := int(floor(dy * float(ch) / float(th)))
			var sy1 := maxi(sy0 + 1, int(ceil((dy + 1) * float(ch) / float(th))))
			var opaque_count := 0
			var total := (sx1 - sx0) * (sy1 - sy0)
			var best_bright := OUTLINE
			var best_lum := -1.0
			var sum_r := 0.0; var sum_g := 0.0; var sum_b := 0.0; var bright_n := 0
			for sy in range(sy0, mini(sy1, ch)):
				for sx in range(sx0, mini(sx1, cw)):
					var c := crop.get_pixel(sx, sy)
					if roundi(c.a * 255.0) >= 128:
						opaque_count += 1
						var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
						if lum >= 0.14:
							sum_r += c.r; sum_g += c.g; sum_b += c.b; bright_n += 1
							if lum > best_lum:
								best_lum = lum
								best_bright = c
			if opaque_count * 2 >= total:
				var chosen := OUTLINE
				if bright_n > 0:
					var avg := Color(sum_r / bright_n, sum_g / bright_n, sum_b / bright_n, 1.0)
					var nearest := best_bright
					var best_d := 999.0
					for sy in range(sy0, mini(sy1, ch)):
						for sx in range(sx0, mini(sx1, cw)):
							var c := crop.get_pixel(sx, sy)
							if roundi(c.a * 255.0) >= 128 and (c.r * 0.299 + c.g * 0.587 + c.b * 0.114) >= 0.14:
								var d := (c.r - avg.r) * (c.r - avg.r) + (c.g - avg.g) * (c.g - avg.g) + (c.b - avg.b) * (c.b - avg.b)
								if d < best_d:
									best_d = d
									nearest = c
					chosen = Color(nearest.r, nearest.g, nearest.b, 1.0)
				out.set_pixel(ox + dx, oy + dy, chosen)
				mask[(oy + dy) * 16 + (ox + dx)] = 1

	var outlined := out.duplicate()
	for y in 16:
		for x in 16:
			if mask[y * 16 + x] == 0:
				var adj := false
				if x > 0 and mask[y * 16 + (x - 1)] == 1: adj = true
				elif x < 15 and mask[y * 16 + (x + 1)] == 1: adj = true
				elif y > 0 and mask[(y - 1) * 16 + x] == 1: adj = true
				elif y < 15 and mask[(y + 1) * 16 + x] == 1: adj = true
				if adj:
					outlined.set_pixel(x, y, OUTLINE)
	return outlined

func bake_medallion(focused: bool) -> Image:
	var s := 54
	var img := new_canvas(s, s)
	var half := 26.5
	var rim_hi := GOLD_PALE if focused else GOLD_BRIGHT
	var rim_mid := GOLD_BRIGHT if focused else GOLD_MID
	var rim_dark := GOLD_MID if focused else GOLD_DARK
	var well_bg := Color("12222d") if focused else Color("0c1620")
	var well_hi := Color("182c3a") if focused else Color("111f2c")

	for y in s:
		for x in s:
			var dx := absf(float(x) - half)
			var dy := absf(float(y) - half)
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.64)
			if oct > 25.8:
				continue
			if oct > 24.6:
				img.set_pixel(x, y, OUTLINE)
			elif oct > 22.8:
				var ul := (float(x) - half) + (float(y) - half)
				if ul < -8.0: img.set_pixel(x, y, rim_hi)
				elif ul > 10.0: img.set_pixel(x, y, rim_dark)
				else: img.set_pixel(x, y, rim_mid)
			elif oct > 21.6:
				img.set_pixel(x, y, OUTLINE)
			elif oct > 20.2:
				img.set_pixel(x, y, SLATE_EDGE)
			else:
				var ul := (float(x) - half) + (float(y) - half)
				if oct > 19.0 and ul < 0.0:
					img.set_pixel(x, y, OUTLINE)
				elif (dx + dy) < 18.0:
					img.set_pixel(x, y, well_hi)
				else:
					img.set_pixel(x, y, well_bg)

	var stud := GOLD_PALE if focused else GOLD_BRIGHT
	for pt in [Vector2i(26, 2), Vector2i(27, 2), Vector2i(26, 51), Vector2i(27, 51), Vector2i(2, 26), Vector2i(2, 27), Vector2i(51, 26), Vector2i(51, 27)]:
		put(img, pt.x, pt.y, stud)
	if focused:
		for pt in [Vector2i(26, 0), Vector2i(27, 0), Vector2i(26, 53), Vector2i(27, 53), Vector2i(0, 26), Vector2i(0, 27), Vector2i(53, 26), Vector2i(53, 27)]:
			put(img, pt.x, pt.y, OUTLINE)
		for pt in [Vector2i(26, 1), Vector2i(27, 1), Vector2i(26, 52), Vector2i(27, 52), Vector2i(1, 26), Vector2i(1, 27), Vector2i(52, 26), Vector2i(52, 27)]:
			put(img, pt.x, pt.y, GOLD_PALE)
	return img

func bake_medallion_ring() -> Image:
	var s := 54
	var img := new_canvas(s, s)
	var half := 26.5
	for y in s:
		for x in s:
			var dx := absf(float(x) - half)
			var dy := absf(float(y) - half)
			var oct := maxf(maxf(dx, dy), (dx + dy) * 0.64)
			if oct <= 21.6 and oct > 20.2:
				var ul := (float(x) - half) + (float(y) - half)
				var shade := 1.0 if ul < -4.0 else (0.72 if ul > 8.0 else 0.88)
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
	return img

func bake_keycap() -> Image:
	var img := new_canvas(20, 16)
	fill_rect(img, 1, 1, 18, 14, SLATE_WELL)
	stroke_rect(img, 1, 0, 18, 16, OUTLINE)
	stroke_rect(img, 0, 1, 20, 14, OUTLINE)
	put(img, 1, 1, OUTLINE); put(img, 18, 1, OUTLINE); put(img, 1, 14, OUTLINE); put(img, 18, 14, OUTLINE)
	for x in range(2, 18):
		put(img, x, 1, GOLD_MID)
		put(img, x, 14, GOLD_DARK)
	for y in range(2, 14):
		put(img, 1, y, GOLD_MID)
		put(img, 18, y, GOLD_DARK)
	put(img, 2, 2, GOLD_BRIGHT)
	return img

func save_and_audit(img: Image, filename: String) -> void:
	var path := OUT_DIR + "/" + filename
	var abs_path := ProjectSettings.globalize_path(path)
	if img.save_png(abs_path) != OK:
		printerr("FAIL: could not save " + path)
		quit(1)
		return
	var colors := {}
	var partial := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var a := roundi(c.a * 255.0)
			if a > 0 and a < 255:
				partial += 1
			elif a == 255:
				colors["%02x%02x%02x" % [roundi(c.r * 255.0), roundi(c.g * 255.0), roundi(c.b * 255.0)]] = true
	if partial != 0:
		printerr("FAIL: partial alpha pixels (%d) in %s" % [partial, filename])
		quit(1)
		return
	print("  %s: %dx%d opaque_colors=%d partial_alpha=%d" % [filename, img.get_width(), img.get_height(), colors.size(), partial])
