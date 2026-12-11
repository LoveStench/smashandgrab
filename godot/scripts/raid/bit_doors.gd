class_name BitDoors
extends RefCounted
## Bit doors (DESIGN §4, Stage 4 plan D8), scene-free: doors shut at the
## start (solid, and no flow-field route through them, so the swarm never
## bashes them) that open for good when the player pays bits at one with E.
## Each vault sits behind one. Events feed the cues; `changed` asks the
## level to refresh the flow fields.

const OPEN_CUE := &"bit_door_open"
const DENY_CUE := &"kit_deny"

var price: int = 60
var changed: bool = false
var event_ids: Array[StringName] = []
var event_positions := PackedVector2Array()

var _grid: RoomGrid
var _cells: Array[Array] = []
var _open: Array[bool] = []


## `cells`: one array of cells per door (as LevelLayout groups them).
func _init(grid: RoomGrid, cells: Array[Array], door_price: int) -> void:
	_grid = grid
	price = door_price
	for door: Array in cells:
		_cells.append(door)
		_open.append(false)
		for cell: Vector2i in door:
			_grid.set_solid(cell, true)


func count() -> int:
	return _cells.size()


func cells(i: int) -> Array:
	return _cells[i]


func is_open(i: int) -> bool:
	return _open[i]


## The door's tiles as one world rectangle.
func bounds(i: int) -> Rect2:
	var box := Rect2(RoomGrid.cell_center(_cells[i][0]), Vector2.ZERO)
	for cell: Vector2i in _cells[i]:
		box = box.expand(RoomGrid.cell_center(cell))
	return box.grow(RoomGrid.TILE * 0.5)


func centre(i: int) -> Vector2:
	return bounds(i).get_center()


## The shut door whose tiles are within `reach` of `at`, nearest first; -1 if none.
func nearest_shut(at: Vector2, reach: float) -> int:
	var best: int = -1
	var best_dist: float = INF
	for i: int in count():
		if _open[i]:
			continue
		var box: Rect2 = bounds(i)
		var d: float = at.distance_to(at.clamp(box.position, box.end))
		if d <= reach and d < best_dist:
			best = i
			best_dist = d
	return best


## Pays `price` from `haul` and opens door i. A shut door that cannot be paid
## for plays the deny cue and stays shut. Returns true if it opened.
func try_open(i: int, haul: RaidHaul) -> bool:
	if i < 0 or i >= count() or _open[i]:
		return false
	if price > 0 and not haul.spend_bits(price):
		_event(DENY_CUE, centre(i))
		return false
	_open[i] = true
	for cell: Vector2i in _cells[i]:
		_grid.set_solid(cell, false)
	changed = true
	_event(OPEN_CUE, centre(i))
	return true


func clear_events() -> void:
	event_ids.clear()
	event_positions.clear()


func _event(id: StringName, at: Vector2) -> void:
	event_ids.append(id)
	event_positions.append(at)
