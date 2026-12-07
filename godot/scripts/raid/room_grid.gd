class_name RoomGrid
extends RefCounted
## Walkability grid for a raid area, one cell per 32px tile. Cells outside the
## grid count as solid, so nothing can leave the map.

const TILE := 32

var width: int = 0
var height: int = 0
var _solid := PackedByteArray()
var _clear := PackedByteArray()
var _clear_dirty: bool = true
var _walkable := PackedByteArray()
var _walkable_dirty: bool = true


func _init(grid_width: int = 0, grid_height: int = 0) -> void:
	width = maxi(grid_width, 0)
	height = maxi(grid_height, 0)
	_solid.resize(width * height)


## Builds a grid from rows of text: '#' is wall, anything else is floor.
## Short rows are padded with wall. Dev and test helper; not the chunk format.
static func from_rows(rows: PackedStringArray) -> RoomGrid:
	var row_width: int = 0
	for row: String in rows:
		row_width = maxi(row_width, row.length())
	var grid := RoomGrid.new(row_width, rows.size())
	for y: int in rows.size():
		for x: int in row_width:
			grid.set_solid(Vector2i(x, y), x >= rows[y].length() or rows[y][x] == "#")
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
		_clear_dirty = true
		_walkable_dirty = true


## True if the cell and all 8 neighbours are open: anything inside it with a
## radius under 16px can move up to 16px without touching a wall.
func is_clear(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return false
	if _clear_dirty:
		_rebuild_clear()
	return _clear[cell.y * width + cell.x] == 1


func _rebuild_clear() -> void:
	_clear.resize(_solid.size())
	for y: int in height:
		for x: int in width:
			_clear[y * width + x] = 1 if _is_open_block(x, y) else 0
	_clear_dirty = false


func _is_open_block(cx: int, cy: int) -> bool:
	for y: int in range(cy - 1, cy + 2):
		for x: int in range(cx - 1, cx + 2):
			if is_solid(Vector2i(x, y)):
				return false
	return true


## The grid as one byte per cell: 1 walkable, 0 solid. Cached until a cell
## changes; treat the returned array as read-only.
func walkable_mask() -> PackedByteArray:
	if _walkable_dirty:
		_walkable.resize(_solid.size())
		for i: int in _solid.size():
			_walkable[i] = 1 - _solid[i]
		_walkable_dirty = false
	return _walkable


func is_solid_at(world: Vector2) -> bool:
	return is_solid(world_to_cell(world))


static func world_to_cell(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) * 0.5


func size_pixels() -> Vector2:
	return Vector2(width, height) * TILE
