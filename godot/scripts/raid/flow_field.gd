class_name FlowField
extends RefCounted
## Shared flow field: one search from the target cell, then one step per cell
## towards its lowest-distance neighbour. Every enemy samples it (one lookup
## each) instead of pathfinding itself, and steers at the centre of the next
## cell, so bodies wider than a point line up with gaps instead of catching on
## corners. Diagonal steps are only taken when both side cells are open (no
## corner cuts).
## A ground field treats gaps as walls; an air field crosses them. Closed
## bulkheads are passable at their cost (RoomGrid.field_costs), so enemies
## take the open route unless the detour is much longer.
## Bounded: with box_size set, the search covers only a box of that many
## cells centred on the target, so its cost does not grow with the level.
## Outside the box (or where no route exists) heading() falls back to
## straight at the target.
## Perf: the search runs on flat arrays (a FIFO for unit steps plus a short
## pending list for costed bulkhead cells); steps are computed lazily, only for
## cells something samples, and cached until the next build.

const UNREACHABLE := 2147483647
const DIAGONALS: Array[Vector2i] = [
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]
const ORTHOGONALS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

var target_cell := Vector2i(-1, -1)
## True for an air field (gaps passable).
var air: bool = false
## Search box in cells (zero = the whole grid).
var box_size := Vector2i.ZERO
## The box the last build searched.
var box := Rect2i()
var _grid: RoomGrid
var _width: int = 0
var _distance := PackedInt32Array()
var _step := PackedVector2Array()
var _step_built := PackedInt32Array()
var _generation: int = 0
var _queue := PackedInt32Array()
var _pending_cell := PackedInt32Array()
var _pending_dist := PackedInt32Array()


func _init(grid: RoomGrid, flying: bool = false, bounds: Vector2i = Vector2i.ZERO) -> void:
	_grid = grid
	air = flying
	box_size = bounds
	_width = grid.width
	var cells: int = grid.width * grid.height
	_distance.resize(cells)
	_distance.fill(UNREACHABLE)
	_step.resize(cells)
	_step_built.resize(cells)
	_step_built.fill(-1)
	_queue.resize(cells * 2 + 1)


## Recomputes the field towards `target`. Does nothing if the target is blocked.
func build(target: Vector2i) -> void:
	if _grid.blocks(target, not air):
		return
	target_cell = target
	box = _box_around(target)
	_generation += 1
	_search(target.y * _width + target.x)


## Goes up with every build: what was worked out from this field holds while it stays.
func builds() -> int:
	return _generation


## Every cell's distance, row by row. To read from, and to let go of before the next build.
func distances() -> PackedInt32Array:
	return _distance


func distance(cell: Vector2i) -> int:
	if not _grid.in_bounds(cell):
		return UNREACHABLE
	return _distance[cell.y * _width + cell.x]


## Unit direction to walk from `world`: towards the centre of the next cell.
## Zero when unreachable, outside the grid or at the target.
func direction_at(world: Vector2) -> Vector2:
	var cell: Vector2i = RoomGrid.world_to_cell(world)
	if not _grid.in_bounds(cell):
		return Vector2.ZERO
	return _direction_in(world, cell, cell.y * _width + cell.x)


## direction_at() for a cell already known to be on the grid. Hot path (one
## call per enemy per tick): the cell centre is worked out inline.
func _direction_in(world: Vector2, cell: Vector2i, index: int) -> Vector2:
	if _step_built[index] != _generation:
		_step[index] = _best_step(cell)
		_step_built[index] = _generation
	var step: Vector2 = _step[index]
	if step == Vector2.ZERO:
		return Vector2.ZERO
	var half: float = RoomGrid.TILE * 0.5
	var to := Vector2(
		(cell.x + step.x) * RoomGrid.TILE + half,
		(cell.y + step.y) * RoomGrid.TILE + half,
	)
	return world.direction_to(to)


## Heading for an enemy at `world` chasing `chase_to`: straight at it within
## `direct_cells` steps of the target cell or outside the box (no field
## there; it closes in until the box covers it), otherwise along the field.
## Inside the box with no route (walled off) it waits: zero. It used to head
## straight in and pile up against the wall (Stage 4 playtest bug).
func heading(world: Vector2, chase_to: Vector2, direct_cells: int) -> Vector2:
	var cell := Vector2i(floori(world.x / RoomGrid.TILE), floori(world.y / RoomGrid.TILE))
	if cell.x < 0 or cell.y < 0 or cell.x >= _width or cell.y >= _grid.height:
		return Vector2.ZERO
	var index: int = cell.y * _width + cell.x
	var d: int = _distance[index]
	if d == UNREACHABLE:
		return Vector2.ZERO if box.has_point(cell) else world.direction_to(chase_to)
	if d <= direct_cells:
		return world.direction_to(chase_to)
	return _direction_in(world, cell, index)


## Heading for an enemy at `world` running from `threat`: to the next cell that
## is further to walk from the target, the one most directly away if several are.
## Never through a closed bulkhead. Zero when cornered.
func heading_away(world: Vector2, threat: Vector2) -> Vector2:
	var cell: Vector2i = RoomGrid.world_to_cell(world)
	var here: int = distance(cell)
	if here == UNREACHABLE:
		return threat.direction_to(world)
	var away: Vector2 = threat.direction_to(world)
	var best: float = -INF
	var best_cell: Vector2i = cell
	for step: Vector2i in ORTHOGONALS + DIAGONALS:
		var next: Vector2i = cell + step
		var d: int = distance(next)
		if d == UNREACHABLE or d <= here or _grid.door_cost(next) > 0:
			continue
		if step.x != 0 and step.y != 0:
			if _grid.blocks(cell + Vector2i(step.x, 0), not air):
				continue
			if _grid.blocks(cell + Vector2i(0, step.y), not air):
				continue
		var score: float = away.dot(Vector2(step).normalized())
		if score > best:
			best = score
			best_cell = next
	return (
		Vector2.ZERO
		if best_cell == cell
		else world.direction_to(RoomGrid.cell_center(best_cell))
	)


## Walking distance in pixels from `world` to the target, or INF where the
## field has no route (walls in between) or outside the box.
func path_pixels(world: Vector2) -> float:
	var d: int = distance(RoomGrid.world_to_cell(world))
	return INF if d == UNREACHABLE else d * RoomGrid.TILE


func _box_around(target: Vector2i) -> Rect2i:
	var full := Rect2i(0, 0, _grid.width, _grid.height)
	if box_size.x <= 0 or box_size.y <= 0:
		return full
	var size := Vector2i(mini(box_size.x, _grid.width), mini(box_size.y, _grid.height))
	var corner: Vector2i = (target - size / 2).clamp(Vector2i.ZERO, full.size - size)
	return Rect2i(corner, size)


## Shortest-path distances (4-neighbour) inside the box, on flat indices.
## Unit-cost cells go through a FIFO (always in distance order); costed cells
## wait in a short pending list and are taken when they are the nearest.
## Hot loop: neighbours are unrolled inline (function calls cost more than
## the work in GDScript).
## The queue never overflows: a unit-cost cell is queued at most once (cells
## leave in distance order, so a later relaxation can't improve one), and it
## holds twice the grid.
func _search(start: int) -> void:
	# Detached from the members while writing, so the packed arrays are not
	# copied on write (each is shared with its member otherwise).
	var dist: PackedInt32Array = _distance
	_distance = PackedInt32Array()
	var queue: PackedInt32Array = _queue
	_queue = PackedInt32Array()
	dist.fill(UNREACHABLE)
	var costs: PackedByteArray = _costs()
	_pending_cell.clear()
	_pending_dist.clear()
	var pending: int = 0
	var w: int = _width
	var x0: int = box.position.x
	var x1: int = box.end.x - 1
	var y0: int = box.position.y
	var y1: int = box.end.y - 1
	dist[start] = 0
	queue[0] = start
	var head: int = 0
	var tail: int = 1
	while true:
		var index: int = -1
		if pending > 0:
			var p: int = _nearest_pending()
			if head >= tail or _pending_dist[p] < dist[queue[head]]:
				index = _pending_cell[p]
				var stale: bool = _pending_dist[p] != dist[index]
				_pending_cell.remove_at(p)
				_pending_dist.remove_at(p)
				pending -= 1
				if stale:
					continue
		if index < 0:
			if head >= tail:
				break
			index = queue[head]
			head += 1
		var here: int = dist[index]
		var x: int = index % w
		var y: int = index / w
		if x > x0:
			var n: int = index - 1
			var cost: int = costs[n]
			if cost != 0 and here + cost < dist[n]:
				dist[n] = here + cost
				if cost == 1:
					queue[tail] = n
					tail += 1
				else:
					_pending_cell.append(n)
					_pending_dist.append(here + cost)
					pending += 1
		if x < x1:
			var n: int = index + 1
			var cost: int = costs[n]
			if cost != 0 and here + cost < dist[n]:
				dist[n] = here + cost
				if cost == 1:
					queue[tail] = n
					tail += 1
				else:
					_pending_cell.append(n)
					_pending_dist.append(here + cost)
					pending += 1
		if y > y0:
			var n: int = index - w
			var cost: int = costs[n]
			if cost != 0 and here + cost < dist[n]:
				dist[n] = here + cost
				if cost == 1:
					queue[tail] = n
					tail += 1
				else:
					_pending_cell.append(n)
					_pending_dist.append(here + cost)
					pending += 1
		if y < y1:
			var n: int = index + w
			var cost: int = costs[n]
			if cost != 0 and here + cost < dist[n]:
				dist[n] = here + cost
				if cost == 1:
					queue[tail] = n
					tail += 1
				else:
					_pending_cell.append(n)
					_pending_dist.append(here + cost)
					pending += 1
	_distance = dist
	_queue = queue


## What a step onto each cell costs, 0 where nothing can go (RouteField has its own).
func _costs() -> PackedByteArray:
	return _grid.field_costs(not air)


func _nearest_pending() -> int:
	var best: int = -1
	for k: int in _pending_dist.size():
		if best < 0 or _pending_dist[k] < _pending_dist[best]:
			best = k
	return best


func _best_step(cell: Vector2i) -> Vector2:
	var w: int = _width
	var h: int = _grid.height
	var best: int = _distance[cell.y * w + cell.x]
	if best == UNREACHABLE or best == 0:
		return Vector2.ZERO
	# Hot after every rebuild (once per occupied cell): bounds and lookups
	# inline, as distance() and blocks() calls cost more than the work.
	var mask: PackedByteArray = _grid.block_mask(not air)
	var best_step := Vector2i.ZERO
	for step: Vector2i in ORTHOGONALS:
		var nx: int = cell.x + step.x
		var ny: int = cell.y + step.y
		if nx < 0 or ny < 0 or nx >= w or ny >= h:
			continue
		var d: int = _distance[ny * w + nx]
		if d < best:
			best = d
			best_step = step
	for step: Vector2i in DIAGONALS:
		var nx: int = cell.x + step.x
		var ny: int = cell.y + step.y
		if nx < 0 or ny < 0 or nx >= w or ny >= h:
			continue
		var d: int = _distance[ny * w + nx]
		# A diagonal only past two open sides (no cutting a wall corner);
		# both are on the grid, as the diagonal cell is.
		if d < best and mask[cell.y * w + nx] == 0 and mask[ny * w + cell.x] == 0:
			best = d
			best_step = step
	return Vector2(best_step)
