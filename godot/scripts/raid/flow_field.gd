class_name FlowField
extends RefCounted
## Shared ground flow field: one breadth-first search from the target cell,
## then one step per cell towards its lowest-distance neighbour. Every enemy
## samples it (one lookup each) instead of pathfinding itself, and steers at
## the centre of the next cell, so bodies wider than a point line up with gaps
## instead of catching on corners. Diagonal steps are only taken when both
## side cells are open (no corner cuts).
## Perf: the search runs on flat arrays; steps are computed lazily, only for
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
var _grid: RoomGrid
var _width: int = 0
var _distance := PackedInt32Array()
var _step := PackedVector2Array()
var _step_built := PackedInt32Array()
var _generation: int = 0


func _init(grid: RoomGrid) -> void:
	_grid = grid
	_width = grid.width
	var cells: int = grid.width * grid.height
	_distance.resize(cells)
	_distance.fill(UNREACHABLE)
	_step.resize(cells)
	_step_built.resize(cells)
	_step_built.fill(-1)


## Recomputes the field towards `target`. Does nothing if the target is solid.
func build(target: Vector2i) -> void:
	if _grid.is_solid(target):
		return
	target_cell = target
	_generation += 1
	_distance = _search(target.y * _width + target.x)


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
	var index: int = cell.y * _width + cell.x
	if _step_built[index] != _generation:
		_step[index] = _best_step(cell)
		_step_built[index] = _generation
	var step: Vector2 = _step[index]
	if step == Vector2.ZERO:
		return Vector2.ZERO
	return world.direction_to(RoomGrid.cell_center(cell + Vector2i(step)))


## Heading for an enemy at `world` chasing `chase_to`: straight at it within
## `direct_cells` steps of the target cell, otherwise along the field.
func heading(world: Vector2, chase_to: Vector2, direct_cells: int) -> Vector2:
	var cell: Vector2i = RoomGrid.world_to_cell(world)
	if not _grid.in_bounds(cell):
		return Vector2.ZERO
	if _distance[cell.y * _width + cell.x] <= direct_cells:
		return world.direction_to(chase_to)
	return direction_at(world)


## Breadth-first distances (4-neighbour) on flat indices.
func _search(start: int) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(_distance.size())
	dist.fill(UNREACHABLE)
	var open: PackedByteArray = _grid.walkable_mask()
	var w: int = _width
	var last_row: int = dist.size() - w
	var queue := PackedInt32Array()
	queue.resize(dist.size())
	queue[0] = start
	dist[start] = 0
	var head: int = 0
	var tail: int = 1
	while head < tail:
		var index: int = queue[head]
		head += 1
		var next_d: int = dist[index] + 1
		var x: int = index % w
		# Unrolled 4-neighbour expansion (left, right, up, down).
		if x > 0 and open[index - 1] == 1 and dist[index - 1] == UNREACHABLE:
			dist[index - 1] = next_d
			queue[tail] = index - 1
			tail += 1
		if x < w - 1 and open[index + 1] == 1 and dist[index + 1] == UNREACHABLE:
			dist[index + 1] = next_d
			queue[tail] = index + 1
			tail += 1
		if index >= w and open[index - w] == 1 and dist[index - w] == UNREACHABLE:
			dist[index - w] = next_d
			queue[tail] = index - w
			tail += 1
		if index < last_row and open[index + w] == 1 and dist[index + w] == UNREACHABLE:
			dist[index + w] = next_d
			queue[tail] = index + w
			tail += 1
	return dist


func _best_step(cell: Vector2i) -> Vector2:
	var best: int = distance(cell)
	if best == UNREACHABLE or best == 0:
		return Vector2.ZERO
	var best_step := Vector2i.ZERO
	for step: Vector2i in ORTHOGONALS:
		var d: int = distance(cell + step)
		if d < best:
			best = d
			best_step = step
	for step: Vector2i in DIAGONALS:
		var d: int = distance(cell + step)
		if d < best and _can_cut(cell, step):
			best = d
			best_step = step
	return Vector2(best_step)


func _can_cut(cell: Vector2i, step: Vector2i) -> bool:
	return (
		not _grid.is_solid(cell + Vector2i(step.x, 0))
		and not _grid.is_solid(cell + Vector2i(0, step.y))
	)
