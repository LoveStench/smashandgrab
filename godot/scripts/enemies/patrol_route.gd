class_name PatrolRoute
extends RefCounted
## A pack's walking route between its start and its turn point, found once
## when the pack is placed: a breadth-first search over walkable cells (gaps
## and walls block), cut down to the corners a walker can go between in a
## straight line. Packs used to walk the straight line and pile up against
## the wall between rooms (playtest bug 2026-12-11).

## How finely a corner-to-corner line is checked (px).
const SAMPLE := 8.0
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]


## The route from `start` to `goal` for a walker of `radius`: the start, the
## corners, then the goal. Just [start] when there is no way through.
static func find(
	grid: RoomGrid,
	start: Vector2,
	goal: Vector2,
	radius: float,
) -> PackedVector2Array:
	var cells: Array[Vector2i] = _cell_path(
		grid,
		RoomGrid.world_to_cell(start),
		RoomGrid.world_to_cell(goal),
	)
	if cells.is_empty():
		return PackedVector2Array([start])
	var points := PackedVector2Array([start])
	for cell: Vector2i in cells.slice(1, cells.size() - 1):
		points.append(RoomGrid.cell_center(cell))
	points.append(goal)
	return _corners(grid, points, radius)


## Cells from `from` to `to` inclusive (4-neighbour, walkable only), or empty.
static func _cell_path(grid: RoomGrid, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if grid.blocks(from, true) or grid.blocks(to, true):
		return []
	var came: Dictionary[Vector2i, Vector2i] = { from: from }
	var queue: Array[Vector2i] = [from]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == to:
			break
		for step: Vector2i in NEIGHBOURS:
			var next: Vector2i = cell + step
			if not came.has(next) and grid.in_bounds(next) and not grid.blocks(next, true):
				came[next] = cell
				queue.append(next)
	if not came.has(to):
		return []
	var path: Array[Vector2i] = [to]
	while path[-1] != from:
		path.append(came[path[-1]])
	path.reverse()
	return path


## Keeps only the points needed: from each kept point, the farthest later
## point reachable in a straight, clear line.
static func _corners(
	grid: RoomGrid,
	points: PackedVector2Array,
	radius: float,
) -> PackedVector2Array:
	var kept := PackedVector2Array([points[0]])
	var at: int = 0
	while at < points.size() - 1:
		var next: int = at + 1
		for k: int in range(points.size() - 1, at + 1, -1):
			if clear_line(grid, points[at], points[k], radius):
				next = k
				break
		kept.append(points[next])
		at = next
	return kept


## True if a walker of `radius` can go straight from `a` to `b`.
static func clear_line(grid: RoomGrid, a: Vector2, b: Vector2, radius: float) -> bool:
	var steps: int = maxi(ceili(a.distance_to(b) / SAMPLE), 1)
	for k: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(k) / steps)
		for corner: Vector2 in [
			Vector2(-radius, -radius),
			Vector2(radius, -radius),
			Vector2(-radius, radius),
			Vector2(radius, radius),
		]:
			if grid.blocks(RoomGrid.world_to_cell(p + corner), true):
				return false
	return true
