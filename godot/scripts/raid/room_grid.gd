class_name RoomGrid
extends RefCounted
## Walkability grid for a raid area, one cell per 32px tile. Cells outside the
## grid count as solid, so nothing can leave the map. Gaps (tears, water)
## block walkers but not flyers or shots. A closed bulkhead is solid (it stops
## movement and shots) but carries a field cost, so flow fields can route
## through it at a price (enemies then bash it).

const TILE := 32
const LINE_STEP := 8.0

var width: int = 0
var height: int = 0
var _solid := PackedByteArray()
var _gap := PackedByteArray()
var _door_cost := PackedByteArray() ## 0 unless the cell is a closed bulkhead.
var _clear := PackedByteArray()
var _clear_air := PackedByteArray()
var _clear_dirty: bool = true
var _costs_ground := PackedByteArray()
var _costs_air := PackedByteArray()
var _walkable := PackedByteArray()
var _walkable_dirty: bool = true


func _init(grid_width: int = 0, grid_height: int = 0) -> void:
	width = maxi(grid_width, 0)
	height = maxi(grid_height, 0)
	_solid.resize(width * height)
	_gap.resize(width * height)
	_door_cost.resize(width * height)


## Builds a grid from rows of text: '#' is wall, '~' is a gap, anything else is floor.
## Short rows are padded with wall. Dev and test helper; not the chunk format.
static func from_rows(rows: PackedStringArray) -> RoomGrid:
	var row_width: int = 0
	for row: String in rows:
		row_width = maxi(row_width, row.length())
	var grid := RoomGrid.new(row_width, rows.size())
	for y: int in rows.size():
		for x: int in row_width:
			grid.set_solid(Vector2i(x, y), x >= rows[y].length() or rows[y][x] == "#")
			if x < rows[y].length() and rows[y][x] == "~":
				grid.set_gap(Vector2i(x, y), true)
	return grid


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func is_solid(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return true
	return _solid[cell.y * width + cell.x] != 0


func set_solid(cell: Vector2i, solid: bool) -> void:
	if in_bounds(cell):
		_solid[cell.y * width + cell.x] = 1 if solid else 0
		_changed()


func is_gap(cell: Vector2i) -> bool:
	return in_bounds(cell) and _gap[cell.y * width + cell.x] != 0


func set_gap(cell: Vector2i, gap: bool) -> void:
	if in_bounds(cell):
		_gap[cell.y * width + cell.x] = 1 if gap else 0
		_changed()


## True if a walker (ground) or flyer cannot enter the cell.
func blocks(cell: Vector2i, ground: bool) -> bool:
	return is_solid(cell) or (ground and is_gap(cell))


## Closes (solid, routed through at `cost`) or opens a bulkhead cell.
func set_door(cell: Vector2i, closed: bool, cost: int) -> void:
	if not in_bounds(cell):
		return
	var i: int = cell.y * width + cell.x
	_solid[i] = 1 if closed else 0
	_door_cost[i] = clampi(cost, 1, 255) if closed else 0
	_changed()


func door_cost(cell: Vector2i) -> int:
	return _door_cost[cell.y * width + cell.x] if in_bounds(cell) else 0


## Per-cell cost for a flow field: 0 blocked, 1 open, a closed bulkhead its
## cost. Cached until a cell changes; treat as read-only.
func field_costs(ground: bool) -> PackedByteArray:
	if _walkable_dirty:
		_rebuild_costs()
	return _costs_ground if ground else _costs_air


func _rebuild_costs() -> void:
	_costs_ground.resize(_solid.size())
	_costs_air.resize(_solid.size())
	_walkable.resize(_solid.size())
	for i: int in _solid.size():
		var air: int = _door_cost[i] if _door_cost[i] > 0 else (0 if _solid[i] != 0 else 1)
		_costs_air[i] = air
		_costs_ground[i] = 0 if _gap[i] != 0 else air
		_walkable[i] = 1 - _solid[i]
	_walkable_dirty = false


func _changed() -> void:
	_clear_dirty = true
	_walkable_dirty = true


## True if the cell and all 8 neighbours are open (for a walker, gaps count
## as closed): anything inside it with a radius under 16px can move up to 16px
## without touching a wall.
func is_clear(cell: Vector2i, ground: bool = true) -> bool:
	if not in_bounds(cell):
		return false
	if _clear_dirty:
		_rebuild_clear()
	return (_clear if ground else _clear_air)[cell.y * width + cell.x] == 1


func _rebuild_clear() -> void:
	_clear.resize(_solid.size())
	_clear_air.resize(_solid.size())
	for y: int in height:
		for x: int in width:
			_clear[y * width + x] = 1 if _is_open_block(x, y, true) else 0
			_clear_air[y * width + x] = 1 if _is_open_block(x, y, false) else 0
	_clear_dirty = false


func _is_open_block(cx: int, cy: int, ground: bool) -> bool:
	for y: int in range(cy - 1, cy + 2):
		for x: int in range(cx - 1, cx + 2):
			if blocks(Vector2i(x, y), ground):
				return false
	return true


## The grid as one byte per cell: 1 walkable, 0 solid. Cached until a cell
## changes; treat the returned array as read-only.
func walkable_mask() -> PackedByteArray:
	if _walkable_dirty:
		_rebuild_costs()
	return _walkable


## True if a straight line from `a` to `b` crosses no solid cell (gaps do
## not block sight or shots). Samples every LINE_STEP pixels.
func line_clear(a: Vector2, b: Vector2) -> bool:
	var length: float = a.distance_to(b)
	var steps: int = maxi(ceili(length / LINE_STEP), 1)
	for k: int in range(1, steps):
		if is_solid_at(a.lerp(b, float(k) / steps)):
			return false
	return true


func is_solid_at(world: Vector2) -> bool:
	return is_solid(world_to_cell(world))


static func world_to_cell(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) * 0.5


func size_pixels() -> Vector2:
	return Vector2(width, height) * TILE
