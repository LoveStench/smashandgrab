class_name RouteGuide
extends RefCounted
## Leads the player through the level (Draft 102): the way to walk now to reach a
## thing, and how far the walk is. Bulkheads count as open (you open them), a shut bit
## door as a long detour, and a crate or a machine as something to go round. One search
## for each thing, kept until a bit door opens. Pure.

## A bit door costs bits: only when there is no other way.
const SHUT_DOOR := 200
const IN_THE_WAY := 30
## How far along the walk it looks for the furthest tile in plain reach.
const AHEAD := 24
const LINE_STEP := 12.0
## This near, or nearly straight on, needs no leading.
const NEAR := 160.0
const DETOUR := 1.5


## The way to a thing from where you stand.
class Way:
	extends RefCounted
	## A unit vector; ZERO if there is no way to walk there.
	var ahead := Vector2.ZERO
	## The walk in pixels.
	var walk: float = INF
	## You can go more or less straight there.
	var is_plain: bool = true


var _grid: RoomGrid
var _open: PackedByteArray
var _doors: BitDoors
var _costs := PackedByteArray()
var _fields: Dictionary[Vector2i, RouteField] = { }
## The things whose search is out of date.
var _stale: Array[Vector2i] = []


## `open`: 1 where the bare level can be walked, doors included (LevelMap.open).
func _init(grid: RoomGrid, open: PackedByteArray, bit_doors: BitDoors) -> void:
	_grid = grid
	_open = open
	_doors = bit_doors


## A bit door opened: every walk may be shorter now. The old ones do until freshen()
## has been round them all.
func forget() -> void:
	_costs = PackedByteArray()
	_stale.assign(_fields.keys())


## Does one search again, if any is out of date (about 4 ms on the biggest hulk).
func freshen() -> void:
	if not _stale.is_empty():
		var target: Vector2i = _stale.pop_back()
		_fields.erase(target)
		_field(target)


## Does the search for the thing at `to` ahead of the first way() to it.
func prepare(to: Vector2) -> void:
	_field(RoomGrid.world_to_cell(to))


func way(from: Vector2, to: Vector2) -> Way:
	var found := Way.new()
	var straight: float = from.distance_to(to)
	var cell: Vector2i = RoomGrid.world_to_cell(from)
	var field: RouteField = _field(RoomGrid.world_to_cell(to))
	if field == null or field.distance(cell) == FlowField.UNREACHABLE:
		return found
	found.walk = maxf(_walk(field, cell), straight)
	found.is_plain = found.walk <= straight * DETOUR + NEAR
	var ahead: Vector2 = _furthest_in_reach(field, from, cell)
	found.ahead = from.direction_to(to if ahead == Vector2.INF else ahead)
	return found


## Diagonals make the real walk shorter than the count of tiles.
func _walk(field: RouteField, cell: Vector2i) -> float:
	return field.distance(cell) * RoomGrid.TILE * 0.85


func _field(target: Vector2i) -> RouteField:
	if _fields.has(target):
		return _fields[target]
	if not _grid.in_bounds(target):
		return null
	if _costs.is_empty():
		_price()
	var made := RouteField.new(_grid, _costs)
	made.search_from(target)
	_fields[target] = made
	return made


func _price() -> void:
	var blocked: PackedByteArray = _grid.player_mask()
	var closed: PackedByteArray = _grid.door_costs()
	_costs.resize(_open.size())
	for i: int in _open.size():
		var free: bool = blocked[i] == 0 or closed[i] > 0
		_costs[i] = 0 if _open[i] == 0 else (1 if free else IN_THE_WAY)
	for k: int in _doors.count():
		if not _doors.is_open(k):
			for cell: Vector2i in _doors.cells(k):
				_costs[cell.y * _grid.width + cell.x] = SHUT_DOOR


## Walks the field and gives the middle of the last tile you could head straight for,
## or INF if that is the thing itself.
func _furthest_in_reach(field: RouteField, from: Vector2, start: Vector2i) -> Vector2:
	var cell: Vector2i = start
	var best := Vector2.INF
	for k: int in AHEAD:
		var next: Vector2i = _next(field, cell)
		if next == cell:
			return Vector2.INF
		var middle: Vector2 = RoomGrid.cell_center(next)
		if best != Vector2.INF and not _is_clear(from, middle):
			return best
		best = middle
		cell = next
	return best


func _next(field: RouteField, cell: Vector2i) -> Vector2i:
	var best: int = field.distance(cell)
	var found: Vector2i = cell
	for step: Vector2i in FlowField.ORTHOGONALS:
		var far: int = field.distance(cell + step)
		if far < best:
			best = far
			found = cell + step
	for step: Vector2i in FlowField.DIAGONALS:
		var far: int = field.distance(cell + step)
		var is_corner: bool = (
			_cost(cell + Vector2i(step.x, 0)) != 1 or _cost(cell + Vector2i(0, step.y)) != 1
		)
		if far < best and not is_corner:
			best = far
			found = cell + step
	return found


func _cost(cell: Vector2i) -> int:
	return _costs[cell.y * _grid.width + cell.x] if _grid.in_bounds(cell) else 0


## Nothing you would walk into on the straight line.
func _is_clear(a: Vector2, b: Vector2) -> bool:
	var steps: int = maxi(ceili(a.distance_to(b) / LINE_STEP), 1)
	for k: int in range(1, steps + 1):
		if _cost(RoomGrid.world_to_cell(a.lerp(b, float(k) / steps))) != 1:
			return false
	return true
