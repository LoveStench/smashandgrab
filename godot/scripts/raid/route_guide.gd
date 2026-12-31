class_name RouteGuide
extends RefCounted
## Leads the player through the level (Draft 102): the way to walk now to reach a
## thing, and how far the walk is. Bulkheads count as open (you open them), a shut bit
## door as a long detour, and a crate or a machine as something to go round. One search
## for each thing, kept until a bit door opens. In a level of rooms it names the exit to
## take, and keeps to it until you leave the room or another is clearly nearer. Pure.

## A bit door costs bits: only when there is no other way.
const SHUT_DOOR := 200
const IN_THE_WAY := 30
## How far along the walk it looks for the furthest tile in plain reach.
const AHEAD := 24
const LINE_STEP := 12.0
## This near, or nearly straight on, needs no leading.
const NEAR := 160.0
const DETOUR := 1.5
## Another exit must save this many tiles to take the arrow over.
const EXIT_SHORTER := 6
## More tiles than any walk through one room.
const ROOM_WALK := 256


## The way to a thing from where you stand.
class Way:
	extends RefCounted
	## A unit vector; ZERO if there is no way to walk there.
	var ahead := Vector2.ZERO
	## The walk in pixels.
	var walk: float = INF
	## You can go more or less straight there.
	var is_plain: bool = true
	## The way out of this room, or null when it is in here with you.
	var exit: Exit


## One of the ways out of a room: a side, and a place along it.
class Exit:
	extends RefCounted
	var room := Vector2i.ZERO
	## Which wall it is in: a unit vector.
	var side := Vector2i.ZERO
	## Where along that wall: 0 in the middle, -1 and 1 at its ends.
	var along: float = 0.0
	## The first tile past it.
	var beyond := Vector2i.ZERO


	func is_same(other: Exit) -> bool:
		return (
			other != null and other.room == room and other.side == side
			and is_equal_approx(other.along, along)
		)


var _grid: RoomGrid
var _open: PackedByteArray
var _doors: BitDoors
var _costs := PackedByteArray()
var _fields: Dictionary[Vector2i, RouteField] = { }
## The things whose search is out of date.
var _stale: Array[Vector2i] = []
## The rooms, or null for a level that has none.
var _rooms: LevelMap
## Thing -> the exit its arrow shows.
var _exits: Dictionary[Vector2i, Exit] = { }


## `open`: 1 where the bare level can be walked, doors included (LevelMap.open).
## `rooms`: only for a level made of rooms; without it there are no exits.
func _init(
	grid: RoomGrid,
	open: PackedByteArray,
	bit_doors: BitDoors,
	rooms: LevelMap = null,
) -> void:
	_grid = grid
	_open = open
	_doors = bit_doors
	_rooms = rooms


## A bit door opened: every walk may be shorter now. The old ones do until freshen()
## has been round them all.
func forget() -> void:
	_costs = PackedByteArray()
	_exits.clear()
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
	if _rooms != null:
		found.exit = _exit(field, cell)
	return found


## The exit to take from `cell`: the one shown so far, while you are in its room and no
## other is clearly nearer.
func _exit(field: RouteField, cell: Vector2i) -> Exit:
	var best: Exit = _nearest_exit(field, cell)
	var held: Exit = _exits.get(field.target_cell)
	if best != null and held != null and held.room == best.room and not held.is_same(best):
		if _by(field, cell, held) < _by(field, cell, best) + EXIT_SHORTER:
			return held
	_exits[field.target_cell] = best
	return best


## Tiles to the thing through `exit`, as if this room were empty.
static func _by(field: RouteField, cell: Vector2i, exit: Exit) -> int:
	var here: Vector2i = (exit.beyond - cell).abs()
	return field.distance(exit.beyond) + here.x + here.y


## Walks the field until it leaves the room.
func _nearest_exit(field: RouteField, start: Vector2i) -> Exit:
	var room: Vector2i = _rooms.room_of(start)
	var cell: Vector2i = start
	for k: int in ROOM_WALK:
		var next: Vector2i = _next(field, cell)
		if next == cell:
			return null
		if _rooms.room_of(next) != room:
			return _exit_at(room, cell, next)
		cell = next
	return null


## The doorway between `cell` and `beyond`. Doorways are in the middle of a slot's side.
func _exit_at(room: Vector2i, cell: Vector2i, beyond: Vector2i) -> Exit:
	var made := Exit.new()
	made.room = room
	made.beyond = beyond
	var from: Vector2i = GeneratedLevel.slot_of(cell)
	made.side = GeneratedLevel.slot_of(beyond) - from
	var box: Rect2i = _rooms.slots_box(room)
	var middle: Vector2 = Vector2(from - box.position) + Vector2.ONE * 0.5
	var share: Vector2 = middle / Vector2(box.size) * 2.0 - Vector2.ONE
	made.along = share.y if made.side.x != 0 else share.x
	return made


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
