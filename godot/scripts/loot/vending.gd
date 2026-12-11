class_name Vending
extends RefCounted
## Every vending machine in a level (DESIGN §5, Draft 21). One machine, one
## product: a machine is two cells, one above the other, solid for good
## (it blocks the player, enemies and both kinds of shot; enemies ignore
## it). The player buys from the machine in reach: a press buys once and
## holding buys again after repeat_delay, then every repeat_interval.

const HEIGHT := 2

## Layout problems found while placing (a machine missing its second cell).
var problems := PackedStringArray()

var _defs: Array[VendingDef] = []
var _kind := PackedInt32Array()
var _origin: Array[Vector2i] = []
var _index_of_cell: Dictionary[Vector2i, int] = { }
var _held: float = -1.0
var _next_buy: float = 0.0


## `cell_ids`: machine id per cell, as LevelLayout reads them (top cell
## first; the cell below carries the same id). `defs`: id -> VendingDef.
func _init(grid: RoomGrid, cell_ids: Dictionary, defs: Dictionary) -> void:
	for cell: Vector2i in cell_ids:
		if not _index_of_cell.has(cell):
			_place(grid, cell, cell_ids[cell], cell_ids, defs)


func count() -> int:
	return _origin.size()


func def_of(i: int) -> VendingDef:
	return _defs[_kind[i]]


## Machine owning `cell`, or -1.
func index_at(cell: Vector2i) -> int:
	return _index_of_cell.get(cell, -1)


func bounds(i: int) -> Rect2:
	return Rect2(Vector2(_origin[i]) * RoomGrid.TILE, Vector2(1, HEIGHT) * RoomGrid.TILE)


func centre(i: int) -> Vector2:
	return bounds(i).get_center()


## The machine whose edge is nearest `at` and within `reach`, or -1.
func in_reach(at: Vector2, reach: float) -> int:
	var best: int = -1
	var best_sq: float = reach * reach
	for i: int in count():
		var rect: Rect2 = bounds(i)
		var nearest := Vector2(
			clampf(at.x, rect.position.x, rect.end.x),
			clampf(at.y, rect.position.y, rect.end.y),
		)
		var dist_sq: float = nearest.distance_squared_to(at)
		if dist_sq <= best_sq:
			best = i
			best_sq = dist_sq
	return best


## Steps the hold-to-repeat timer. True when a purchase should happen this
## tick: on the press, then after `delay` and every `interval` while held.
func want_buy(held: bool, delta: float, delay: float, interval: float) -> bool:
	if not held:
		_held = -1.0
		return false
	if _held < 0.0:
		_held = 0.0
		_next_buy = delay
		return true
	_held += delta
	if _held + 0.0001 < _next_buy:
		return false
	_next_buy += interval
	return true


func _place(
	grid: RoomGrid,
	cell: Vector2i,
	id: String,
	cell_ids: Dictionary,
	defs: Dictionary,
) -> void:
	if not defs.has(id):
		problems.append("%s: no vending machine kind '%s'" % [cell, id])
		return
	var below: Vector2i = cell + Vector2i(0, 1)
	if cell_ids.get(below, "") != id or _index_of_cell.has(below):
		problems.append("%s: %s machine needs its cell below too" % [cell, id])
		return
	var def: VendingDef = defs[id]
	var kind: int = _defs.find(def)
	if kind < 0:
		kind = _defs.size()
		_defs.append(def)
	var index: int = count()
	_kind.append(kind)
	_origin.append(cell)
	for part: Vector2i in [cell, below]:
		_index_of_cell[part] = index
		grid.set_solid(part, true)
