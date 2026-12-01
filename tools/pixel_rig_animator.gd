class_name PixelRigAnimator
extends RefCounted
## Deterministic Video-3 color-block articulated pixel rig baker.
## Segments an approved Pixel Snapper pose into cohesive anatomical parts (head, torso,
## trailing cloak, front/back legs, and outer weapon/arm silhouette) without ever slicing
## through faces or torso cores. Preserves 100% approved source palette, binary alpha,
## and pixel-identical idle0.

const PART_EMPTY := 0
const PART_BACK_CLOAK := 1
const PART_BACK_ARM := 2
const PART_BACK_LEG := 3
const PART_TORSO := 4
const PART_FRONT_LEG := 5
const PART_FRONT_ARM := 6
const PART_WEAPON := 7
const PART_HEAD := 8

## Direction row mapping (backward-compatible 0..3 cardinals + 4..7 diagonals):
## 0=S, 1=E, 2=N, 3=W, 4=SE, 5=NE, 6=NW, 7=SW
const DIR_VECTORS := [
	Vector2i(0, 1),   # 0: S
	Vector2i(1, 0),   # 1: E
	Vector2i(0, -1),  # 2: N
	Vector2i(-1, 0),  # 3: W
	Vector2i(1, 1),   # 4: SE
	Vector2i(1, -1),  # 5: NE
	Vector2i(-1, -1), # 6: NW
	Vector2i(-1, 1),  # 7: SW
]

## Video-3 style bright flat color-block palette (used ONLY for debug/preview sketch exports).
const DEBUG_PART_COLORS := {
	PART_BACK_CLOAK: Color("9b59b6"),
	PART_BACK_ARM: Color("b02a46"),
	PART_BACK_LEG: Color("e67e22"),
	PART_TORSO: Color("2d8cf0"),
	PART_FRONT_LEG: Color("f5d033"),
	PART_FRONT_ARM: Color("ff4757"),
	PART_WEAPON: Color("00d2d3"),
	PART_HEAD: Color("7bed4d"),
}

static func _aim_for(direction: int) -> Vector2i:
	if direction >= 0 and direction < DIR_VECTORS.size():
		return DIR_VECTORS[direction]
	return Vector2i.DOWN

static func _find_boot_center_and_bounds(base: Image, w: int, h: int) -> Dictionary:
	var min_x := w
	var max_x := -1
	var min_y := h
	var max_y := -1
	for y in range(h):
		for x in range(w):
			if base.get_pixel(x, y).a > 0.5:
				if x < min_x: min_x = x
				if x > max_x: max_x = x
				if y < min_y: min_y = y
				if y > max_y: max_y = y
	if max_x < min_x:
		return {"min_x": 0, "max_x": 0, "min_y": 0, "max_y": 0, "body_cx": w / 2, "body_top_y": 0, "leg_min_x": 0, "leg_max_x": 0}

	# Locate the densest contiguous horizontal body core in the torso band (ignores detached staffs/bows).
	var sample_y0 := maxi(min_y, max_y - 34)
	var sample_y1 := maxi(min_y, max_y - 14)
	var col_counts := PackedInt32Array()
	col_counts.resize(w)
	for x in range(min_x, max_x + 1):
		var count := 0
		for y in range(sample_y0, sample_y1 + 1):
			if base.get_pixel(x, y).a > 0.5:
				count += 1
		col_counts[x] = count

	var best_span := Vector2i(min_x, max_x)
	var best_mass := -1
	var cur_start := -1
	var cur_mass := 0
	for x in range(min_x, max_x + 1):
		if col_counts[x] > 0:
			if cur_start < 0:
				cur_start = x
				cur_mass = 0
			cur_mass += col_counts[x]
		else:
			if cur_start >= 0:
				if cur_mass > best_mass:
					best_mass = cur_mass
					best_span = Vector2i(cur_start, x - 1)
				cur_start = -1
	if cur_start >= 0 and cur_mass > best_mass:
		best_span = Vector2i(cur_start, max_x)

	var body_cx: int = (best_span.x + best_span.y) / 2

	# Measure true head crown top: first row whose contiguous run around body_cx reaches >=16px wide
	# (ignores narrow off-side staff orbs like Sera's or sword tips like Brann's), then step back up to the crown.
	var body_top_y := max_y
	for y in range(min_y, max_y + 1):
		var run := _row_connected_to_center(base, y, body_cx, w)
		if run.x >= 0 and (run.y - run.x + 1) >= 16:
			body_top_y = maxi(min_y, y - 4)
			break
	if body_top_y == max_y:
		body_top_y = min_y

	# Sample ONLY the bottom 7px sole/boot band to isolate true boots from narrow ground-touching staffs (<=5px wide).
	var boot_y0 := maxi(min_y, max_y - 6)
	var boot_cols := PackedByteArray()
	boot_cols.resize(w)
	for x in range(maxi(0, body_cx - 20), mini(w - 1, body_cx + 20) + 1):
		for y in range(boot_y0, max_y + 1):
			if base.get_pixel(x, y).a > 0.5:
				boot_cols[x] = 1
				break

	var spans: Array[Vector2i] = []
	var s := -1
	for x in range(maxi(0, body_cx - 20), mini(w - 1, body_cx + 20) + 2):
		var occ := x < w and boot_cols[x] == 1
		if occ and s < 0:
			s = x
		elif not occ and s >= 0:
			spans.append(Vector2i(s, x - 1))
			s = -1

	var max_span_w := 0
	for sp in spans:
		max_span_w = maxi(max_span_w, sp.y - sp.x + 1)

	var leg_min_x := body_cx
	var leg_max_x := body_cx
	var found_boot := false
	for sp in spans:
		var span_w: int = sp.y - sp.x + 1
		# Reject narrow (<=5px) detached ground-touching staffs/bows whenever a real boot span (>=6px) exists.
		if span_w < 6 and max_span_w >= 6:
			continue
		if not found_boot:
			leg_min_x = sp.x
			leg_max_x = sp.y
			found_boot = true
		else:
			leg_min_x = mini(leg_min_x, sp.x)
			leg_max_x = maxi(leg_max_x, sp.y)

	if not found_boot:
		leg_min_x = maxi(min_x, body_cx - 10)
		leg_max_x = mini(max_x, body_cx + 10)
	else:
		body_cx = (leg_min_x + leg_max_x) / 2

	return {
		"min_x": min_x,
		"max_x": max_x,
		"min_y": min_y,
		"max_y": max_y,
		"body_cx": body_cx,
		"body_top_y": body_top_y,
		"leg_min_x": leg_min_x,
		"leg_max_x": leg_max_x,
	}

static func _row_connected_to_center(base: Image, y: int, cx: int, w: int) -> Vector2i:
	# Find the continuous horizontal opaque run containing cx (or nearest opaque within +-4px of cx).
	var seed_x := -1
	for d in range(0, 7):
		if cx + d < w and base.get_pixel(cx + d, y).a > 0.5:
			seed_x = cx + d
			break
		if cx - d >= 0 and base.get_pixel(cx - d, y).a > 0.5:
			seed_x = cx - d
			break
	if seed_x < 0:
		return Vector2i(-1, -1)
	var lx := seed_x
	while lx > 0 and base.get_pixel(lx - 1, y).a > 0.5:
		lx -= 1
	var rx := seed_x
	while rx < w - 1 and base.get_pixel(rx + 1, y).a > 0.5:
		rx += 1
	return Vector2i(lx, rx)

static func segment_pose(base: Image, direction: int, cfg: Dictionary = {}) -> Dictionary:
	var w := base.get_width()
	var h := base.get_height()
	var bounds := _find_boot_center_and_bounds(base, w, h)
	var body_cx: int = bounds.body_cx
	var body_top_y: int = bounds.body_top_y
	var max_y: int = bounds.max_y
	var body_h: int = maxi(24, max_y - body_top_y + 1)
	var head_ratio: float = float(cfg.get("head_ratio", 0.42))
	var leg_height: int = int(cfg.get("leg_height", clampi(roundi(body_h * 0.17), 11, 14)))
	var neck_y: int = body_top_y + roundi(body_h * head_ratio)
	var hip_y: int = max_y - leg_height
	var waist_y: int = hip_y - clampi(roundi(body_h * 0.16), 9, 14)
	var aim := _aim_for(direction)
	var is_side: bool = (direction == 1 or direction == 3)
	var is_diag: bool = (direction >= 4)
	var leg_min_x: int = bounds.leg_min_x
	var leg_max_x: int = bounds.leg_max_x
	# On side views, a single stacked boot is <=18px wide; if a front-held staff base touches the toe (e.g. Sera),
	# cap the front rim at 18px from the heel so the staff remains PART_WEAPON instead of striding as a foot.
	if is_side and (leg_max_x - leg_min_x + 1) > 18:
		if aim.x > 0:
			leg_max_x = leg_min_x + 17
		else:
			leg_min_x = leg_max_x - 17
	var explicit_weapon: Rect2i = cfg.get("weapon_rect", Rect2i())

	var parts := PackedByteArray()
	parts.resize(w * h)
	var core_half_w: int = int(cfg.get("core_half_w", 11 if (is_side or is_diag) else 12))

	for y in range(h):
		var head_run := _row_connected_to_center(base, y, body_cx, w) if y < neck_y else Vector2i(-1, -1)
		for x in range(w):
			if base.get_pixel(x, y).a < 0.5:
				continue
			var idx := y * w + x
			var dx := x - body_cx
			var part := PART_TORSO

			# 1. Explicit weapon rect takes priority (plus any tall staff orb strictly above orb_max_y).
			if explicit_weapon.has_area() and (explicit_weapon.has_point(Vector2i(x, y)) or y < int(cfg.get("orb_max_y", 0))):
				part = PART_WEAPON
			# 2. Head / hat / hood band: keep the entire continuous head run 100% intact (NEVER slice faces/brims!).
			elif y < neck_y:
				if head_run.x >= 0 and x >= head_run.x and x <= head_run.y:
					part = PART_HEAD
				elif not explicit_weapon.has_area():
					part = PART_WEAPON
				else:
					part = PART_HEAD
			# 3. Legs & boots band (hip_y .. max_y).
			elif y >= hip_y:
				if x < leg_min_x or x > leg_max_x:
					if (is_side or is_diag) and (dx * aim.x) < 0:
						part = PART_BACK_CLOAK
					elif not explicit_weapon.has_area():
						part = PART_WEAPON
					else:
						part = PART_BACK_CLOAK
				elif is_side:
					part = PART_FRONT_LEG
				elif is_diag:
					part = PART_FRONT_LEG if (dx * aim.x) >= 0 else PART_BACK_LEG
				else:
					part = PART_FRONT_LEG if x < body_cx else PART_BACK_LEG
			# 4. Torso / Cloak / Outer Weapon band (neck_y .. hip_y - 1).
			else:
				if is_side or is_diag:
					var forward_dot := dx * aim.x
					# Keep central torso + shoulder cohesive (no vertical chest slits!).
					if forward_dot < -core_half_w + 2:
						part = PART_BACK_CLOAK
					elif not explicit_weapon.has_area() and forward_dot > core_half_w + 1:
						part = PART_WEAPON
					else:
						part = PART_TORSO
				else:
					# Front (S) / Back (N): outer lateral arms/weapons + lower cape hem corners.
					if not explicit_weapon.has_area() and absf(float(dx)) > float(core_half_w + 3):
						part = PART_WEAPON
					elif absf(float(dx)) > float(core_half_w):
						if direction == 0:
							part = PART_FRONT_ARM if dx < 0 else PART_BACK_ARM
						else:
							part = PART_FRONT_ARM if dx > 0 else PART_BACK_ARM
					elif y >= waist_y + 4 and absf(float(dx)) >= float(core_half_w - 2):
						part = PART_BACK_CLOAK
					else:
						part = PART_TORSO
			parts[idx] = part

	# Filter tiny detached fragments (<18px) out of PART_WEAPON back to PART_TORSO/PART_BACK_CLOAK so stray
	# headband/collar/pauldron corners never rotate independently during attacks.
	var w_seen := PackedByteArray()
	w_seen.resize(w * h)
	for y in range(h):
		for x in range(w):
			var idx := y * w + x
			if parts[idx] != PART_WEAPON or w_seen[idx] != 0:
				continue
			var q: Array[int] = [idx]
			w_seen[idx] = 1
			var comp: Array[int] = []
			var head_i := 0
			while head_i < q.size():
				var cur := q[head_i]
				head_i += 1
				comp.append(cur)
				var cx := cur % w
				var cy := cur / w
				for dy in range(-1, 2):
					var ny := cy + dy
					if ny < 0 or ny >= h: continue
					for dx2 in range(-1, 2):
						var nx := cx + dx2
						if nx < 0 or nx >= w: continue
						var ni := ny * w + nx
						if w_seen[ni] == 0 and parts[ni] == PART_WEAPON:
							w_seen[ni] = 1
							q.append(ni)
			if comp.size() < 18:
				for ci in comp:
					var cy2 := ci / w
					parts[ci] = PART_HEAD if cy2 < neck_y else PART_TORSO

	return {
		"parts": parts,
		"bounds": bounds,
		"neck_y": neck_y,
		"waist_y": waist_y,
		"hip_y": hip_y,
		"body_cx": body_cx,
		"body_top_y": body_top_y,
		"max_y": max_y,
		"body_h": body_h,
		"direction": direction,
		"is_side": is_side,
		"is_diag": is_diag,
	}

static func _plot_pixel(dst: Image, part_buf: PackedByteArray, w: int, h: int, at: Vector2i, col: Color, part_id: int) -> void:
	if at.x < 0 or at.x >= w or at.y < 0 or at.y >= h:
		return
	dst.set_pixel(at.x, at.y, col)
	part_buf[at.y * w + at.x] = part_id

static func _bridge_seams(img: Image, part_buf: PackedByteArray, hip_y: int, neck_y: int) -> void:
	# Close 1px internal cracks opened at joints (neck / hip / cloak seam) using strictly approved neighbor pixels.
	var w := img.get_width()
	var h := img.get_height()
	var fills: Array[Dictionary] = []
	var y_min := maxi(1, neck_y - 3)
	var y_max := mini(h - 2, hip_y + 5)
	for y in range(y_min, y_max + 1):
		for x in range(1, w - 1):
			if img.get_pixel(x, y).a > 0.5:
				continue
			var up := img.get_pixel(x, y - 1)
			var dn := img.get_pixel(x, y + 1)
			var lt := img.get_pixel(x - 1, y)
			var rt := img.get_pixel(x + 1, y)
			var occ := (1 if up.a > 0.5 else 0) + (1 if dn.a > 0.5 else 0) + (1 if lt.a > 0.5 else 0) + (1 if rt.a > 0.5 else 0)
			if occ >= 3:
				var chosen := up if up.a > 0.5 else (dn if dn.a > 0.5 else lt)
				var pid := part_buf[(y - 1) * w + x] if up.a > 0.5 else part_buf[(y + 1) * w + x]
				fills.append({"x": x, "y": y, "c": chosen, "p": pid})
			elif up.a > 0.5 and dn.a > 0.5:
				var up_p := part_buf[(y - 1) * w + x]
				var dn_p := part_buf[(y + 1) * w + x]
				if up_p != dn_p and (lt.a > 0.5 or rt.a > 0.5):
					fills.append({"x": x, "y": y, "c": up, "p": up_p})
			elif lt.a > 0.5 and rt.a > 0.5:
				var lt_p := part_buf[y * w + (x - 1)]
				var rt_p := part_buf[y * w + (x + 1)]
				if lt_p != rt_p and (up.a > 0.5 or dn.a > 0.5):
					fills.append({"x": x, "y": y, "c": lt, "p": lt_p})
	for f in fills:
		img.set_pixel(f.x, f.y, f.c)
		part_buf[f.y * w + f.x] = f.p

static func animate(base: Image, direction: int, state: String, frame: int, cfg: Dictionary = {}) -> Image:
	if state == "idle" and frame == 0:
		return base.duplicate()
	var seg := segment_pose(base, direction, cfg)
	return animate_from_segmentation(base, seg, state, frame, cfg, false)

static func render_debug_sketch(base: Image, direction: int, state: String, frame: int, cfg: Dictionary = {}) -> Image:
	var seg := segment_pose(base, direction, cfg)
	return animate_from_segmentation(base, seg, state, frame, cfg, true)

static func animate_from_segmentation(base: Image, seg: Dictionary, state: String, frame: int, cfg: Dictionary = {}, debug_blocks: bool = false) -> Image:
	var w := base.get_width()
	var h := base.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color.TRANSPARENT)
	var part_buf := PackedByteArray()
	part_buf.resize(w * h)

	var parts: PackedByteArray = seg.parts
	var direction: int = seg.direction
	var aim := _aim_for(direction)
	var is_side: bool = seg.is_side
	var is_diag: bool = seg.is_diag
	var neck_y: int = seg.neck_y
	var waist_y: int = seg.waist_y
	var hip_y: int = seg.hip_y
	var max_y: int = seg.max_y
	var body_top_y: int = seg.body_top_y
	var role: String = str(cfg.get("role", "sword"))
	var origin_x: int = int(cfg.get("origin_x", seg.bounds.min_x))

	if state == "idle" and frame == 0 and debug_blocks:
		for y in range(h):
			for x in range(w):
				var pid := parts[y * w + x]
				if pid != PART_EMPTY:
					_plot_pixel(out, part_buf, w, h, Vector2i(x, y), Color(DEBUG_PART_COLORS.get(pid, Color.WHITE)), pid)
		return out

	if state == "death":
		return _animate_death(base, seg, frame, origin_x, debug_blocks)

	var buckets := {}
	for p in [PART_BACK_CLOAK, PART_BACK_ARM, PART_BACK_LEG, PART_TORSO, PART_FRONT_LEG, PART_FRONT_ARM, PART_WEAPON, PART_HEAD]:
		buckets[p] = PackedVector2Array()
	for y in range(h):
		for x in range(w):
			var pid := parts[y * w + x]
			if pid != PART_EMPTY:
				buckets[pid].append(Vector2(x, y))

	# Side views duplicate the full idle boot silhouette into opposing BACK_LEG & FRONT_LEG during walk frames
	# so two solid, crisp boots scissor past each other with clear stride readability.
	if is_side and state == "move":
		buckets[PART_BACK_LEG] = buckets[PART_FRONT_LEG]

	# Painter's depth order: BACK_LEG draws cleanly behind TORSO & FRONT_LEG; HEAD sits cleanly on top of TORSO.
	var draw_order: Array[int] = [PART_BACK_CLOAK, PART_BACK_ARM, PART_BACK_LEG, PART_FRONT_LEG, PART_TORSO, PART_FRONT_ARM, PART_WEAPON, PART_HEAD]
	if direction == 2 or direction == 5 or direction == 6:
		draw_order = [PART_FRONT_ARM, PART_BACK_ARM, PART_BACK_LEG, PART_FRONT_LEG, PART_TORSO, PART_WEAPON, PART_BACK_CLOAK, PART_HEAD]

	var leg_span: float = maxf(6.0, float(max_y - hip_y))
	var torso_span: float = maxf(14.0, float(hip_y - neck_y))
	var head_span: float = maxf(16.0, float(hip_y - body_top_y))

	for pid in draw_order:
		if state == "attack" and pid == PART_WEAPON:
			continue
		var pts: PackedVector2Array = buckets[pid]
		for pt in pts:
			var x := int(pt.x)
			var y := int(pt.y)
			var at := Vector2i(x, y)
			var col: Color = DEBUG_PART_COLORS.get(pid, Color.WHITE) if debug_blocks else base.get_pixel(x, y)

			match state:
				"idle":
					var torso_dy: int = [0, 1, 1, 0][frame]
					var head_dy: int = [0, 0, 1, 1][frame]
					match pid:
						PART_HEAD:
							at.y += head_dy
						PART_TORSO, PART_FRONT_ARM, PART_BACK_ARM:
							at.y += torso_dy
						PART_WEAPON:
							at.y += [0, 1, 1, 0][frame]
						PART_BACK_CLOAK:
							at.y += torso_dy
							if y >= waist_y:
								var sway_dir := -aim.x if aim.x != 0 else 1
								at.x += sway_dir * [0, 1, 1, 0][frame]
						PART_FRONT_LEG, PART_BACK_LEG:
							pass

				"move":
					# 6-frame Richard Williams walk cycle:
					# 0: Contact L-fwd | 1: Down/Squash | 2: Passing L-up | 3: Contact R-fwd | 4: Down/Squash | 5: Passing R-up
					var torso_dy: int = [0, 1, -1, 0, 1, -1][frame]
					var head_dy: int = [-1, 0, 0, -1, 0, 0][frame]
					var travel_x: int = aim.x
					var forward_lean: int = [1, 2, 1, 1, 2, 1][frame]

					if is_side or is_diag:
						var stride_scale: float = 1.0 if is_side else 0.8
						var leg_t: float = clampf(float(y - hip_y) / leg_span, 0.0, 1.0)
						var torso_t: float = clampf(float(hip_y - y) / torso_span, 0.0, 1.0)
						# Wide, expressive opposing elliptical leg strides (0 at hip -> +-5px at boot, -3px lift on passing).
						var front_leg_dx: int = roundi(float([5, 2, -2, -5, -2, 2][frame]) * stride_scale * leg_t) * travel_x
						var front_leg_dy: int = roundi(float([0, 0, -1, 0, -2, -3][frame]) * leg_t)
						var back_leg_dx: int = roundi(float([-5, -2, 2, 5, 2, -2][frame]) * stride_scale * leg_t) * travel_x
						var back_leg_dy: int = roundi(float([0, -2, -3, 0, 0, -1][frame]) * leg_t)
						var weapon_pump_x: int = roundi(float([1, 2, 2, 1, 0, 1][frame]) * stride_scale) * travel_x
						var weapon_pump_y: int = ([-1, 0, 1, 1, 0, -1][frame] if role == "sword" else [0, 1, 0, 0, 1, 0][frame])
						match pid:
							PART_FRONT_LEG:
								at.x += front_leg_dx
								at.y += front_leg_dy
							PART_BACK_LEG:
								at.x += back_leg_dx
								at.y += back_leg_dy
							PART_TORSO:
								# Smooth monotonic forward lean from hip (0) to neck (forward_lean) — zero internal cracks!
								at.x += roundi(float(forward_lean) * torso_t) * travel_x
								at.y += torso_dy
							PART_HEAD:
								at.x += forward_lean * travel_x
								at.y += head_dy
							PART_WEAPON:
								# Attached smoothly to forward-leaning torso with subtle counter-swing.
								at.x += weapon_pump_x
								at.y += torso_dy + weapon_pump_y
							PART_BACK_CLOAK:
								# Monotonic trailing flutter behind torso (max 2px lag from torso back).
								var cloak_t: float = clampf(float(y - neck_y) / maxf(12.0, float(max_y - neck_y)), 0.0, 1.0)
								var drag_x: int = roundi(float([1, 2, 2, 1, 2, 1][frame]) * cloak_t)
								at.x -= travel_x * drag_x
								at.y += torso_dy - (1 if cloak_t > 0.65 and frame in [2, 5] else 0)
							PART_FRONT_ARM, PART_BACK_ARM:
								at.x += roundi(float(forward_lean) * torso_t) * travel_x
								at.y += torso_dy
					else:
						# Front (S) / Back (N): foreshortened alternating knee lift + counter-pumping arms + torso sway.
						var leg_t: float = clampf(float(y - hip_y) / leg_span, 0.0, 1.0)
						var sway_x: int = [0, 1, 1, 0, -1, -1][frame]
						match pid:
							PART_FRONT_LEG:
								at.y += roundi(float([0, -2, -3, 1, 0, 0][frame]) * leg_t)
								at.x += roundi(float([0, 1, 1, 0, 0, 0][frame]) * leg_t)
							PART_BACK_LEG:
								at.y += roundi(float([1, 0, 0, 0, -2, -3][frame]) * leg_t)
								at.x -= roundi(float([0, 0, 0, 0, 1, 1][frame]) * leg_t)
							PART_TORSO:
								at.x += sway_x
								at.y += torso_dy
							PART_HEAD:
								at.x += sway_x
								at.y += head_dy
							PART_FRONT_ARM:
								at.x += sway_x
								at.y += torso_dy + [1, 1, 0, -1, -2, -1][frame]
							PART_BACK_ARM:
								at.x += sway_x
								at.y += torso_dy + [-1, -2, -1, 1, 1, 0][frame]
							PART_WEAPON:
								at.x += sway_x
								at.y += torso_dy + ([1, 0, -1, -1, 0, 1][frame] if role == "sword" else [0, -1, 0, 0, 1, 0][frame])
							PART_BACK_CLOAK:
								var hem_t: float = clampf(float(y - waist_y) / maxf(10.0, float(max_y - waist_y)), 0.0, 1.0)
								at.x += sway_x + roundi(float([0, 1, 2, 0, -1, -2][frame]) * hem_t)
								at.y += torso_dy

				"attack":
					var aim_x := aim.x
					var aim_y := aim.y
					var height_t: float = clampf(float(hip_y - y) / head_span, 0.0, 1.0)
					if role == "sword":
						match pid:
							PART_FRONT_LEG:
								var step_k: int = [0, 3, 2, 0][frame]
								at.x += aim_x * step_k
								at.y += aim_y * mini(2, step_k)
							PART_BACK_LEG:
								at.x -= aim_x * [1, 1, 0, 0][frame]
							PART_TORSO, PART_HEAD:
								var shift := roundi(lerpf(float([-1, 2, 1, 0][frame]), float([-3, 6, 4, 1][frame]), height_t))
								at.x += aim_x * shift
								at.y += aim_y * clampi(shift, -2, 3) + [1, 1, 0, 0][frame]
							PART_FRONT_ARM, PART_WEAPON:
								var reach: int = [-2, 6, 4, 1][frame]
								at.x += aim_x * reach + ([-2, 3, 2, 0][frame] if aim_x == 0 else 0)
								at.y += aim_y * clampi(reach, -2, 4) + [-2, 2, 1, 0][frame]
							PART_BACK_ARM:
								at.x -= aim_x * [0, 2, 1, 0][frame]
								at.y += [1, 0, 0, 0][frame]
							PART_BACK_CLOAK:
								at.x -= aim_x * [0, 2, 1, 0][frame]
								at.y += [1, -1, 0, 0][frame]
					elif role == "bow":
						match pid:
							PART_FRONT_LEG:
								at.x += aim_x * [1, 2, 1, 0][frame]
							PART_BACK_LEG:
								at.x -= aim_x * [1, 1, 0, 0][frame]
							PART_TORSO, PART_HEAD:
								var shift := roundi(lerpf(float([-1, 1, 1, 0][frame]), float([-3, 3, 2, 0][frame]), height_t))
								at.x += aim_x * shift
								at.y += [1, -1, 0, 0][frame]
							PART_FRONT_ARM, PART_WEAPON:
								at.x += aim_x * [-2, 4, 2, 0][frame]
								at.y += [0, -1, 0, 0][frame]
							PART_BACK_ARM:
								at.x -= aim_x * [2, 1, 0, 0][frame]
								at.y += [0, -1, 0, 0][frame]
							PART_BACK_CLOAK:
								at.x -= aim_x * [0, 2, 1, 0][frame]
					else:
						match pid:
							PART_FRONT_LEG:
								at.x += aim_x * [0, 2, 1, 0][frame]
							PART_BACK_LEG:
								pass
							PART_TORSO, PART_HEAD:
								var shift := roundi(lerpf(float([-1, 2, 1, 0][frame]), float([-2, 5, 3, 1][frame]), height_t))
								at.x += aim_x * shift
								at.y += [-2, -1, 0, 0][frame]
							PART_FRONT_ARM, PART_WEAPON:
								at.x += aim_x * [-1, 4, 2, 0][frame]
								at.y += [-3, -1, 0, 0][frame]
							PART_BACK_ARM:
								at.y += [-1, 0, 0, 0][frame]
							PART_BACK_CLOAK:
								at.x -= aim_x * [0, 2, 1, 0][frame]
								at.y += [-1, 0, 0, 0][frame]

				"hurt":
					var knock := 3 if frame == 0 else 1
					match pid:
						PART_HEAD:
							at.x -= aim.x * (knock + 1)
							at.y -= aim.y * knock + (1 if frame == 0 else 0)
						PART_TORSO, PART_FRONT_ARM, PART_BACK_ARM, PART_WEAPON:
							at.x -= aim.x * knock
							at.y -= aim.y * knock
						PART_BACK_CLOAK:
							at.x += aim.x * (1 if frame == 0 else 0)
						PART_FRONT_LEG, PART_BACK_LEG:
							pass

			_plot_pixel(out, part_buf, w, h, at, col, pid)

	if not debug_blocks:
		_bridge_seams(out, part_buf, hip_y, neck_y)

	# Render articulated, inverse-mapped hand-pivoted weapon swing/tilt on top of the attack pose
	# (zero holes, 100% approved source palette, binary alpha, plus blade smear on sword impact).
	if state == "attack":
		_render_attack_weapons(base, out, part_buf, seg, buckets[PART_WEAPON], frame, role, debug_blocks)
	return out

static func _render_attack_weapons(base: Image, dst: Image, part_buf: PackedByteArray, seg: Dictionary, weapon_pts: PackedVector2Array, frame: int, role: String, debug_blocks: bool) -> void:
	if weapon_pts.is_empty():
		return
	var w := base.get_width()
	var h := base.get_height()
	var body_cx: int = seg.body_cx
	var waist_y: int = seg.waist_y
	var direction: int = seg.direction
	var aim := _aim_for(direction)

	# Split weapon pixels into left-of-center and right-of-center clusters so dual-blade heroes
	# (e.g. Swordmaster front/back) independently pivot both blades in a dramatic cross-slash.
	var left_pts := PackedVector2Array()
	var right_pts := PackedVector2Array()
	for pt in weapon_pts:
		if int(pt.x) < body_cx:
			left_pts.append(pt)
		else:
			right_pts.append(pt)
	var clusters: Array[Dictionary] = []
	if left_pts.size() >= 10:
		clusters.append({"pts": left_pts, "side": -1})
	if right_pts.size() >= 10:
		clusters.append({"pts": right_pts, "side": 1})
	if clusters.is_empty():
		clusters.append({"pts": weapon_pts, "side": 1 if aim.x >= 0 else -1})

	for cluster in clusters:
		var pts: PackedVector2Array = cluster.pts
		var side: int = cluster.side
		var mask := PackedByteArray()
		mask.resize(w * h)
		var wmin_x := w
		var wmax_x := -1
		var wmin_y := h
		var wmax_y := -1
		var sum_x := 0.0
		var sum_y := 0.0
		var bright_col := Color.TRANSPARENT
		var bright_lum := -1.0
		var mid_col := Color.TRANSPARENT
		var mid_lum := -1.0
		for pt in pts:
			var px := int(pt.x)
			var py := int(pt.y)
			mask[py * w + px] = 1
			if px < wmin_x: wmin_x = px
			if px > wmax_x: wmax_x = px
			if py < wmin_y: wmin_y = py
			if py > wmax_y: wmax_y = py
			sum_x += float(px)
			sum_y += float(py)
			var c := base.get_pixel(px, py)
			var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			if lum > bright_lum:
				mid_lum = bright_lum
				mid_col = bright_col
				bright_lum = lum
				bright_col = c
			elif lum > mid_lum and lum < bright_lum - 0.04:
				mid_lum = lum
				mid_col = c
		if mid_col.a < 0.5:
			mid_col = bright_col

		# Determine anatomical grip pivot for each weapon archetype.
		var pivot := Vector2(sum_x / float(pts.size()), sum_y / float(pts.size()))
		if role == "sword":
			var hand_ref := Vector2(float(body_cx + side * 10), float(waist_y + 2))
			var best_d2 := 999999.0
			for pt in pts:
				var d2 := pt.distance_squared_to(hand_ref)
				if d2 < best_d2:
					best_d2 = d2
					pivot = pt
		elif role == "bow":
			pivot = Vector2(sum_x / float(pts.size()), float(wmin_y + wmax_y) * 0.5)
		else:
			pivot = Vector2(sum_x / float(pts.size()), clampf(float(waist_y - 2), float(wmin_y + 4), float(wmax_y - 4)))

		# Determine signed swing direction & expressive 4-frame angle + hand lunge offsets.
		# Positive swing_dir swings forward/downward along the facing side.
		var swing_dir: float = float(aim.x) if aim.x != 0 else float(-side if direction == 0 else side)
		# On diagonal SE/SW where a sword sits behind center (e.g. Aren SE sword on left), swing inward/downward across front.
		if seg.is_diag and side * aim.x < 0:
			swing_dir = float(aim.x)

		var angle_deg: float = 0.0
		var hand_off := Vector2.ZERO
		if role == "sword":
			angle_deg = [-34.0, 62.0, 86.0, 20.0][frame] * swing_dir
			# Keep the weapon grip firmly anchored to the lunging hand (no detachment gap).
			var reach_x: float = float([-2, 3, 2, 1][frame])
			var reach_y: float = float([-2, 1, 2, 0][frame])
			if aim.x != 0:
				hand_off = Vector2(reach_x * float(aim.x), reach_y + float(aim.y) * float([-1, 1, 1, 0][frame]))
			else:
				hand_off = Vector2(float(-side) * float([-1, 4, 2, 1][frame]), float(aim.y) * float([-1, 3, 2, 0][frame]) + float([-2, 1, 1, 0][frame]))
		elif role == "bow":
			angle_deg = [-14.0, 20.0, 8.0, 0.0][frame] * swing_dir
			hand_off = Vector2(float(aim.x) * float([-2, 3, 1, 0][frame]), float([-1, -2, 0, 0][frame]) + float(aim.y) * float([0, 2, 1, 0][frame]))
		else:
			# Mage staff: high arcane lift back -> decisive forward thrust tilt -> sweep settle.
			angle_deg = [-16.0, 28.0, 16.0, 4.0][frame] * swing_dir
			hand_off = Vector2(float(aim.x) * float([-1, 3, 2, 1][frame]), float([-4, -1, 1, 0][frame]) + float(aim.y) * float([-1, 2, 1, 0][frame]))

		var angle_rad := deg_to_rad(angle_deg)
		var dst_pivot := pivot + hand_off

		# Compute max weapon radius from pivot for tight rotated bounding box & blade smear.
		var max_r := 0.0
		for pt in pts:
			max_r = maxf(max_r, pt.distance_to(pivot))
		var pad_r := int(ceilf(max_r)) + 2
		var dmin_x := maxi(0, int(floorf(dst_pivot.x)) - pad_r)
		var dmax_x := mini(w - 1, int(ceilf(dst_pivot.x)) + pad_r)
		var dmin_y := maxi(0, int(floorf(dst_pivot.y)) - pad_r)
		var dmax_y := mini(h - 1, int(ceilf(dst_pivot.y)) + pad_r)

		# 1. Palette-locked pixel blade smear fan behind the sword on impact frame (frame == 1).
		if role == "sword" and frame == 1 and not debug_blocks and bright_col.a > 0.5 and max_r >= 8.0:
			var smear_steps := [
				{"deg": angle_deg - 19.0 * swing_dir, "col": mid_col},
				{"deg": angle_deg - 12.0 * swing_dir, "col": bright_col},
				{"deg": angle_deg - 5.0 * swing_dir, "col": bright_col},
			]
			for sm in smear_steps:
				var s_rad := deg_to_rad(float(sm.deg))
				var sca := cos(-s_rad)
				var ssa := sin(-s_rad)
				var s_col: Color = sm.col
				for dy in range(dmin_y, dmax_y + 1):
					for dx in range(dmin_x, dmax_x + 1):
						var rx := float(dx) - dst_pivot.x
						var ry := float(dy) - dst_pivot.y
						var dist := sqrt(rx * rx + ry * ry)
						if dist < max_r * 0.45:
							continue
						var sx := roundi(pivot.x + rx * sca - ry * ssa)
						var sy := roundi(pivot.y + rx * ssa + ry * sca)
						if sx >= 0 and sx < w and sy >= 0 and sy < h and mask[sy * w + sx] == 1:
							if dst.get_pixel(dx, dy).a < 0.5 or part_buf[dy * w + dx] == PART_WEAPON:
								_plot_pixel(dst, part_buf, w, h, Vector2i(dx, dy), s_col, PART_WEAPON)

		# 2. Inverse-mapped nearest-neighbor rotated weapon blit (zero holes, exact approved palette).
		var ca := cos(-angle_rad)
		var sa := sin(-angle_rad)
		var dbg_col: Color = DEBUG_PART_COLORS.get(PART_WEAPON, Color.CYAN)
		for dy in range(dmin_y, dmax_y + 1):
			for dx in range(dmin_x, dmax_x + 1):
				var rx := float(dx) - dst_pivot.x
				var ry := float(dy) - dst_pivot.y
				var sx := roundi(pivot.x + rx * ca - ry * sa)
				var sy := roundi(pivot.y + rx * sa + ry * ca)
				if sx >= 0 and sx < w and sy >= 0 and sy < h and mask[sy * w + sx] == 1:
					var col: Color = dbg_col if debug_blocks else base.get_pixel(sx, sy)
					_plot_pixel(dst, part_buf, w, h, Vector2i(dx, dy), col, PART_WEAPON)
	return

static func _animate_death(base: Image, seg: Dictionary, frame: int, origin_x: int, debug_blocks: bool) -> Image:
	var w := base.get_width()
	var h := base.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color.TRANSPARENT)
	var ground_y: int = h - 2
	var parts: PackedByteArray = seg.parts
	for y in range(h):
		for x in range(w):
			var pid := parts[y * w + x]
			if pid == PART_EMPTY:
				continue
			var at := Vector2i(x, y)
			if frame in [1, 2]:
				at.x += int((ground_y - y) * (0.07 if frame == 1 else 0.13))
				at.y = ground_y - int((ground_y - y) * (0.88 if frame == 1 else 0.68))
			elif frame >= 3:
				at.x = 5 + ground_y - y
				at.y = ground_y - int((x - origin_x) * [0.75, 0.6, 0.45][frame - 3])
			if at.x >= 0 and at.x < w and at.y >= 0 and at.y < h:
				var col: Color = DEBUG_PART_COLORS.get(pid, Color.WHITE) if debug_blocks else base.get_pixel(x, y)
				out.set_pixel(at.x, at.y, col)
	return out
