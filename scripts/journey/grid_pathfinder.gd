extends RefCounted
## CSC13007 Part 4.4 — A* Grid Pathfinding (AStarGrid2D) for Flying Enemies (Bat / Eye).
## Builds a lightweight 32x32px room navigation grid from room solids, ground, and closed shortcut gates
## so aerial foes intelligently route around stone pillars, walls, and overhangs instead of stalling.

const Rooms = preload("res://scripts/journey/rooms.gd")
const Shortcuts = preload("res://scripts/journey/shortcuts.gd")

const CELL := 32

var room_id: String = ""
var top_y: int = 0
var bottom_y: int = 360
var cols: int = 1
var rows: int = 1
var grid: AStarGrid2D
var _gate_cells: Array[Vector2i] = []

func build(id: String, cfg: Dictionary, gate_open: bool = false) -> void:
	room_id = id
	top_y = int(cfg.get("top", 0))
	bottom_y = Rooms.bottom_y(id)
	cols = maxi(2, int(ceil(float(cfg.w) / float(CELL))))
	rows = maxi(2, int(ceil(float(bottom_y - top_y) / float(CELL))))

	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, cols, rows)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(float(CELL) * 0.5, float(top_y) + float(CELL) * 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()

	# 1. Mark subterranean ground cells as solid
	for c in cols:
		var wx := (float(c) + 0.5) * float(CELL)
		var fy := float(Rooms.floor_y(id, wx))
		for r in rows:
			var wy := float(top_y) + (float(r) + 0.5) * float(CELL)
			if wy > fy - 6.0:
				grid.set_point_solid(Vector2i(c, r), true)

	# 2. Mark architectural solid walls / ceilings / slabs as obstacles
	for b in cfg.get("solids", []):
		var x0 := int(floor(float(b[0]) / float(CELL)))
		var x1 := int(floor((float(b[0]) + float(b[2]) - 1.0) / float(CELL)))
		var y0 := int(floor((float(b[1]) - float(top_y)) / float(CELL)))
		var y1 := int(floor((float(b[1]) + float(b[3]) - 1.0 - float(top_y)) / float(CELL)))
		for c in range(maxi(0, x0), mini(cols - 1, x1) + 1):
			for r in range(maxi(0, y0), mini(rows - 1, y1) + 1):
				grid.set_point_solid(Vector2i(c, r), true)

	# 3. Mark closed one-way shortcut gate column as solid until latched open
	_gate_cells.clear()
	if Shortcuts.GATES.has(id):
		var sg: Array = Shortcuts.GATES[id]
		var gx := float(sg[0])
		var gy := float(sg[1])
		var gh := float(sg[2])
		var gc := clampi(int(floor(gx / float(CELL))), 0, cols - 1)
		var r0 := clampi(int(floor((gy - gh - float(top_y)) / float(CELL))), 0, rows - 1)
		var r1 := clampi(int(floor((gy - 2.0 - float(top_y)) / float(CELL))), 0, rows - 1)
		for r in range(r0, r1 + 1):
			var cell := Vector2i(gc, r)
			_gate_cells.append(cell)
			if not gate_open:
				grid.set_point_solid(cell, true)

func open_shortcut_gate() -> void:
	if grid == null:
		return
	for cell in _gate_cells:
		grid.set_point_solid(cell, false)

func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(
		clampi(int(floor(pos.x / float(CELL))), 0, cols - 1),
		clampi(int(floor((pos.y - float(top_y)) / float(CELL))), 0, rows - 1)
	)

func _nearest_free(cell: Vector2i) -> Vector2i:
	if not grid.is_point_solid(cell):
		return cell
	for rad in range(1, 4):
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var nc := Vector2i(clampi(cell.x + dx, 0, cols - 1), clampi(cell.y + dy, 0, rows - 1))
				if not grid.is_point_solid(nc):
					return nc
	return cell

func has_line_of_sight(from_pos: Vector2, to_pos: Vector2) -> bool:
	if grid == null:
		return true
	var dist := from_pos.distance_to(to_pos)
	var steps := maxi(1, int(ceil(dist / 20.0)))
	for i in range(1, steps):
		var pt := from_pos.lerp(to_pos, float(i) / float(steps))
		if grid.is_point_solid(world_to_cell(pt)):
			return false
	return true

func next_direction(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	if grid == null:
		return (to_pos - from_pos).normalized()
	if has_line_of_sight(from_pos, to_pos):
		return (to_pos - from_pos).normalized()
	var c0 := _nearest_free(world_to_cell(from_pos))
	var c1 := _nearest_free(world_to_cell(to_pos))
	if c0 == c1:
		return (to_pos - from_pos).normalized()
	var path: PackedVector2Array = grid.get_point_path(c0, c1)
	if path.size() >= 2:
		var wp: Vector2 = path[1]
		if from_pos.distance_to(wp) < 12.0 and path.size() >= 3:
			wp = path[2]
		return (wp - from_pos).normalized()
	return (to_pos - from_pos).normalized()
