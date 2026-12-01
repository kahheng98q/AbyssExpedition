extends SceneTree

# Deterministic 1:1 native pixel-art icon baker for Active Skills & Combat Dash.
# Produces binary-alpha (0 or 255), dark-outlined (#0b1420) 40x40 and 16x16 atlases.
const OUT_DIR := "res://assets/ui/skills/"
const INK := Color("0b1420")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var sheet_40 := Image.create(240, 40, false, Image.FORMAT_RGBA8)
	sheet_40.fill(Color(0, 0, 0, 0))
	var sheet_16 := Image.create(96, 16, false, Image.FORMAT_RGBA8)
	sheet_16.fill(Color(0, 0, 0, 0))
	var dash_16 := Image.create(48, 16, false, Image.FORMAT_RGBA8)
	dash_16.fill(Color(0, 0, 0, 0))

	var skills := [
		Callable(self, "_draw_orbit"),
		Callable(self, "_draw_chain"),
		Callable(self, "_draw_nova"),
		Callable(self, "_draw_meteor"),
		Callable(self, "_draw_glaive"),
		Callable(self, "_draw_pyre"),
	]
	for idx in range(skills.size()):
		var icon20 := Image.create(20, 20, false, Image.FORMAT_RGBA8)
		icon20.fill(Color(0, 0, 0, 0))
		skills[idx].call(icon20)
		_add_outline(icon20, INK)
		# Crisp 2x integer upscale for 40x40 medallion icon (2px chunky pixel art matching 40x40 slot).
		var icon40 := _upscale_2x(icon20)
		sheet_40.blit_rect(icon40, Rect2i(0, 0, 40, 40), Vector2i(idx * 40, 0))
		# Crisp 16x16 HUD icon built natively on 16x16 grid.
		var icon16 := _downsample_crisp_16(icon20)
		sheet_16.blit_rect(icon16, Rect2i(0, 0, 16, 16), Vector2i(idx * 16, 0))

	var dashes := [
		Callable(self, "_draw_dash_sword"),
		Callable(self, "_draw_dash_bow"),
		Callable(self, "_draw_dash_mage"),
	]
	for idx in range(dashes.size()):
		var d16 := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		d16.fill(Color(0, 0, 0, 0))
		dashes[idx].call(d16)
		_add_outline(d16, INK)
		dash_16.blit_rect(d16, Rect2i(0, 0, 16, 16), Vector2i(idx * 16, 0))

	var p40 := ProjectSettings.globalize_path(OUT_DIR + "skill_icons_40.png")
	var p16 := ProjectSettings.globalize_path(OUT_DIR + "skill_icons_16.png")
	var pd16 := ProjectSettings.globalize_path(OUT_DIR + "dash_icons_16.png")
	sheet_40.save_png(p40)
	sheet_16.save_png(p16)
	dash_16.save_png(pd16)
	print("BAKED skill_icons_40.png (%dx%d) sha256=%s" % [sheet_40.get_width(), sheet_40.get_height(), FileAccess.get_file_as_bytes(p40).hex_encode().sha256_text()])
	print("BAKED skill_icons_16.png (%dx%d) sha256=%s" % [sheet_16.get_width(), sheet_16.get_height(), FileAccess.get_file_as_bytes(p16).hex_encode().sha256_text()])
	print("BAKED dash_icons_16.png (%dx%d) sha256=%s" % [dash_16.get_width(), dash_16.get_height(), FileAccess.get_file_as_bytes(pd16).hex_encode().sha256_text()])
	quit(0)

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))

func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx - dy
	while true:
		_px(img, x0, y0, c)
		if x0 == x1 and y0 == y1: break
		var e2 := 2 * err
		if e2 > -dy:
			err -= dy
			x0 += sx
		if e2 < dx:
			err += dx
			y0 += sy

func _circle(img: Image, cx: int, cy: int, r: int, c: Color, fill: bool = false) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			var d2 := (x - cx) * (x - cx) + (y - cy) * (y - cy)
			if fill:
				if d2 <= r * r: _px(img, x, y, c)
			else:
				if d2 <= r * r + r and d2 >= maxi(0, r * r - r): _px(img, x, y, c)

func _add_outline(img: Image, outline: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var mark: Array[Vector2i] = []
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.5: continue
			var touches := false
			for off: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + off.x
				var ny: int = y + off.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and img.get_pixel(nx, ny).a > 0.5:
					touches = true
					break
			if touches: mark.append(Vector2i(x, y))
	for pt in mark:
		img.set_pixel(pt.x, pt.y, outline)

func _upscale_2x(src: Image) -> Image:
	var out := Image.create(src.get_width() * 2, src.get_height() * 2, false, Image.FORMAT_RGBA8)
	for y in range(src.get_height()):
		for x in range(src.get_width()):
			var c := src.get_pixel(x, y)
			var a := 1.0 if c.a >= 0.5 else 0.0
			var bc := Color(c.r, c.g, c.b, a)
			out.set_pixel(x * 2, y * 2, bc)
			out.set_pixel(x * 2 + 1, y * 2, bc)
			out.set_pixel(x * 2, y * 2 + 1, bc)
			out.set_pixel(x * 2 + 1, y * 2 + 1, bc)
	return out

func _downsample_crisp_16(src20: Image) -> Image:
	# Center-crop/sample 20x20 into crisp 16x16 preserving dark outlines and bright core.
	var out := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in range(16):
		for x in range(16):
			var sx := clampi(int(round(float(x) * 19.0 / 15.0)), 0, 19)
			var sy := clampi(int(round(float(y) * 19.0 / 15.0)), 0, 19)
			var c := src20.get_pixel(sx, sy)
			if c.a >= 0.5:
				out.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	return out

# 0: Runeblade Orbit (Orbiting twin silver-gold rune blades around an aged-gold ring)
func _draw_orbit(img: Image) -> void:
	var ring_dark := Color("7d6338")
	var ring_gold := Color("e9ce95")
	var steel_mid := Color("9bb6c9")
	var steel_hi := Color("eef7fb")
	_circle(img, 10, 10, 6, ring_dark, false)
	_px(img, 10, 4, ring_gold); _px(img, 16, 10, ring_gold); _px(img, 10, 16, ring_gold); _px(img, 4, 10, ring_gold)
	# Center rune diamond
	_circle(img, 10, 10, 2, ring_gold, true)
	_px(img, 10, 10, steel_hi)
	# Top-right blade
	_line(img, 11, 6, 16, 2, steel_mid)
	_line(img, 12, 6, 16, 3, steel_hi)
	_px(img, 11, 7, ring_gold); _px(img, 13, 7, ring_gold)
	# Bottom-left blade
	_line(img, 9, 14, 4, 18, steel_mid)
	_line(img, 8, 14, 4, 17, steel_hi)
	_px(img, 9, 13, ring_gold); _px(img, 7, 13, ring_gold)

# 1: Storm Chain (Jagged pale-sky lightning bolt with electric gold sparks)
func _draw_chain(img: Image) -> void:
	var bolt_mid := Color("69b5e6")
	var bolt_hi := Color("e3f6ff")
	var spark := Color("f3dc9e")
	_line(img, 12, 2, 7, 9, bolt_mid)
	_line(img, 13, 2, 8, 9, bolt_hi)
	_line(img, 7, 9, 13, 9, bolt_hi)
	_line(img, 8, 10, 14, 10, bolt_mid)
	_line(img, 13, 10, 7, 17, bolt_mid)
	_line(img, 12, 10, 6, 17, bolt_hi)
	# Arc sparks
	_px(img, 4, 5, spark); _px(img, 5, 6, bolt_hi)
	_px(img, 16, 13, spark); _px(img, 15, 14, bolt_hi)
	_px(img, 4, 14, bolt_mid); _px(img, 15, 5, spark)

# 2: Glacial Ring (Crystalline 6-point frost star inside an ice ring)
func _draw_nova(img: Image) -> void:
	var ice_deep := Color("5a9ec2")
	var ice_mid := Color("9ad9f0")
	var ice_hi := Color("ecfaff")
	_circle(img, 10, 10, 7, ice_deep, false)
	_line(img, 10, 2, 10, 18, ice_mid)
	_line(img, 2, 10, 18, 10, ice_mid)
	_line(img, 5, 5, 15, 15, ice_mid)
	_line(img, 15, 5, 5, 15, ice_mid)
	_circle(img, 10, 10, 2, ice_hi, true)
	for pt in [Vector2i(10, 3), Vector2i(10, 17), Vector2i(3, 10), Vector2i(17, 10)]:
		_px(img, pt.x, pt.y, ice_hi)

# 3: Astral Meteors (Descending golden comet with indigo tail & star glint)
func _draw_meteor(img: Image) -> void:
	var indigo := Color("6f7cc9")
	var gold_mid := Color("e2b154")
	var gold_hi := Color("fff2c2")
	# Tail streaks
	_line(img, 16, 3, 9, 10, indigo)
	_line(img, 17, 5, 11, 11, indigo)
	_line(img, 14, 2, 8, 8, gold_mid)
	_line(img, 16, 4, 10, 10, gold_mid)
	# Meteor core
	_circle(img, 8, 12, 4, gold_mid, true)
	_circle(img, 7, 12, 2, gold_hi, true)
	# Star sparkles
	_px(img, 4, 6, gold_hi); _px(img, 15, 14, gold_hi); _px(img, 12, 16, indigo)

# 4: Tide Glaive (Spinning 3-blade coastal-teal crescent chakram)
func _draw_glaive(img: Image) -> void:
	var teal_deep := Color("2f7f82")
	var teal_mid := Color("75d6cb")
	var pearl := Color("e4fbf7")
	_circle(img, 10, 10, 5, teal_deep, false)
	# 4 curved swept blades
	_line(img, 10, 5, 15, 3, teal_mid); _line(img, 11, 5, 14, 4, pearl)
	_line(img, 15, 10, 17, 15, teal_mid); _line(img, 15, 11, 16, 14, pearl)
	_line(img, 10, 15, 5, 17, teal_mid); _line(img, 9, 15, 6, 16, pearl)
	_line(img, 5, 10, 3, 5, teal_mid); _line(img, 5, 9, 4, 6, pearl)
	_circle(img, 10, 10, 2, teal_mid, true)
	_px(img, 10, 10, pearl)

# 5: Cinder Pyre (Warm amber-ochre rune brazier / swirling ember flame — never enemy red)
func _draw_pyre(img: Image) -> void:
	var bronze := Color("8d5d2f")
	var amber := Color("e6a04c")
	var cream := Color("ffefc2")
	# Base rune circle
	_line(img, 4, 15, 16, 15, bronze)
	_line(img, 5, 16, 15, 16, amber)
	# Layered ember flame
	for y in range(6, 15):
		var half := 5 - int(absf(float(y - 11)) * 0.8)
		for x in range(10 - half, 10 + half + 1):
			_px(img, x, y, amber)
	_line(img, 10, 3, 10, 6, amber)
	_px(img, 9, 5, amber); _px(img, 11, 6, amber)
	# Bright inner core
	for y in range(9, 14):
		var half := 2 if y >= 10 and y <= 12 else 1
		for x in range(10 - half, 10 + half + 1):
			_px(img, x, y, cream)
	_px(img, 5, 7, cream); _px(img, 15, 8, amber)

# Dash 0: Sword Lunge (16x16)
func _draw_dash_sword(img: Image) -> void:
	var hi := Color("eef7fb")
	var mid := Color("8cc2d9")
	var gold := Color("e9ce95")
	_line(img, 2, 6, 6, 6, mid)
	_line(img, 1, 9, 5, 9, mid)
	_line(img, 6, 12, 13, 3, hi)
	_line(img, 7, 12, 14, 4, mid)
	_line(img, 4, 10, 8, 14, gold)

# Dash 1: Bow Vault (16x16)
func _draw_dash_bow(img: Image) -> void:
	var teal := Color("75d6cb")
	var hi := Color("e9fbf7")
	var gold := Color("e9ce95")
	_line(img, 2, 12, 8, 6, teal)
	_line(img, 4, 13, 10, 7, hi)
	_line(img, 6, 5, 13, 5, hi)
	_line(img, 11, 3, 13, 5, gold)
	_line(img, 11, 7, 13, 5, gold)

# Dash 2: Mage Blink (16x16)
func _draw_dash_mage(img: Image) -> void:
	var violet := Color("b697e8")
	var hi := Color("f0e6ff")
	var gold := Color("f3dc9e")
	_line(img, 2, 8, 6, 8, violet)
	_line(img, 10, 2, 10, 14, violet)
	_line(img, 4, 8, 14, 8, violet)
	_circle(img, 10, 8, 2, hi, true)
	_px(img, 10, 8, gold)
	_px(img, 6, 4, gold); _px(img, 14, 12, gold)
