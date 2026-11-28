extends SceneTree
## Read-only Godot 4 atlas validation, independent of project classes/packages.

func _initialize() -> void:
	var args = OS.get_cmdline_user_args()
	var config = {"--sheet": "", "--cell-width": 32, "--cell-height": 32, "--columns": 0, "--rows": 0, "--max-colors": 16}
	var allow_empty: bool = false
	var allow_partial_alpha: bool = false
	var index: int = 0
	while index < args.size():
		var key: String = args[index]
		if key == "--allow-empty": allow_empty = true
		elif key == "--allow-partial-alpha": allow_partial_alpha = true
		elif config.has(key) and index + 1 < args.size():
			index += 1
			if key == "--sheet": config[key] = args[index]
			elif not args[index].is_valid_int() or args[index].to_int() <= 0:
				fail("Expected positive integer for " + key, 2)
				return
			else: config[key] = args[index].to_int()
		else:
			fail("Unknown or incomplete argument: " + key, 2)
			return
		index += 1
	if config["--sheet"].is_empty():
		fail("Required: --sheet <PNG path>", 2)
		return
	var image = Image.new()
	var error = image.load(config["--sheet"])
	if error != OK:
		fail("Cannot read sheet: " + str(error), 2)
		return
	var cell = Vector2i(config["--cell-width"], config["--cell-height"])
	var dimensions = image.get_size()
	var issues: Array[String] = []
	if dimensions.x % cell.x != 0 or dimensions.y % cell.y != 0:
		issues.append("Image dimensions are not divisible by the cell size")
	var columns: int = dimensions.x / cell.x
	var rows: int = dimensions.y / cell.y
	if config["--columns"] > 0 and config["--columns"] != columns: issues.append("Unexpected column count")
	if config["--rows"] > 0 and config["--rows"] != rows: issues.append("Unexpected row count")
	var palette: Dictionary = {}
	var partial_alpha: int = 0
	var occupied: Dictionary = {}
	for y in range(dimensions.y):
		for x in range(dimensions.x):
			var color = image.get_pixel(x, y)
			if color.a > 0 and color.a < 1: partial_alpha += 1
			if color.a > 0:
				palette[color.to_rgba32()] = true
				occupied[Vector2i(x / cell.x, y / cell.y)] = true
	var empty_cells: int = columns * rows - occupied.size()
	if palette.size() > config["--max-colors"]: issues.append("Palette exceeds configured budget")
	if partial_alpha > 0 and not allow_partial_alpha: issues.append("Partial-alpha source pixels found")
	if empty_cells > 0 and not allow_empty: issues.append("Empty animation cells found")
	if palette.is_empty(): issues.append("Sheet is entirely transparent")
	print(JSON.stringify({"sheet": config["--sheet"], "width": dimensions.x, "height": dimensions.y, "cell_width": cell.x, "cell_height": cell.y, "columns": columns, "rows": rows, "colors": palette.size(), "partial_alpha_pixels": partial_alpha, "empty_cells": empty_cells, "issues": issues, "valid": issues.is_empty()}))
	quit(0 if issues.is_empty() else 1)

func fail(message: String, code: int) -> void:
	printerr(message)
	quit(code)
