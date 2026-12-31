class_name LevelMap
extends RefCounted
## The shape of a level, for the minimap (Draft 102): where you can walk, and one line
## round it, a room at a time as you enter each. Only geometry: nothing standing on
## the floor is on it, and neither are pillars or holes standing free inside a room.
## A door's tiles count as floor (the view puts a bar across a shut one). Made from
## the layout before anything is placed on it; all numbers are in tiles. Pure.

## Something standing free in one room is left out if it is smaller than this.
const SMALL := 60
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
## Marching squares: which of the four sides (top, right, bottom, left) the line joins,
## by which corners (CORNERS, bit by bit) are floor.
const JOINS: Array[Array] = [
	[],
	[[0, 3]],
	[[0, 1]],
	[[3, 1]],
	[[1, 2]],
	[[0, 1], [2, 3]],
	[[0, 2]],
	[[3, 2]],
	[[2, 3]],
	[[0, 2]],
	[[0, 3], [1, 2]],
	[[1, 2]],
	[[1, 3]],
	[[0, 1]],
	[[0, 3]],
	[],
]
## The middles of those sides, in half tiles from the corner tile's own corner.
const MIDDLES: Array[Vector2i] = [Vector2i(2, 1), Vector2i(3, 2), Vector2i(2, 3), Vector2i(1, 2)]

var width: int = 0
var height: int = 0
## 1 where you can walk, doors included, row by row.
var open := PackedByteArray()
## The line round what has been seen.
var lines: Array[PackedVector2Array] = []
## The floor of what has been seen, a strip a row.
var floors: Array[Rect2] = []
## Goes up when a room is added.
var revision: int = 0

## `open` with the small things filled in.
var _shape := PackedByteArray()
var _origins: Dictionary[Vector2i, Vector2i] = { }
var _seen: Dictionary[Vector2i, bool] = { }
var _traced: Dictionary[Vector2i, bool] = { }


## `doors`: groups of cells. `origins`: slot -> the first slot of its room, for rooms
## of more than one slot; a slot that is not in it is a room of its own.
func _init(grid: RoomGrid, doors: Array[Array], origins: Dictionary[Vector2i, Vector2i]) -> void:
	width = grid.width
	height = grid.height
	_origins = origins
	var blocked: PackedByteArray = grid.player_mask()
	open.resize(blocked.size())
	for i: int in blocked.size():
		open[i] = 1 - blocked[i]
	for door: Array in doors:
		for cell: Vector2i in door:
			open[cell.y * width + cell.x] = 1
	_shape = open.duplicate()
	_leave_out_small()


static func of(layout: LevelLayout, level: GeneratedLevel) -> LevelMap:
	var none: Dictionary[Vector2i, Vector2i] = { }
	var doors: Array[Array] = layout.bulkheads + layout.bit_doors
	return LevelMap.new(layout.grid, doors, level.origin_of if level != null else none)


func room_of(cell: Vector2i) -> Vector2i:
	var slot: Vector2i = GeneratedLevel.slot_of(cell)
	return _origins.get(slot, slot)


## The slots a room covers.
func slots_box(room: Vector2i) -> Rect2i:
	var box := Rect2i(room, Vector2i.ONE)
	for slot: Vector2i in _slots_of(room):
		box = box.merge(Rect2i(slot, Vector2i.ONE))
	return box


func is_seen(cell: Vector2i) -> bool:
	return _seen.has(room_of(cell))


func is_floor(cell: Vector2i) -> bool:
	return _in_bounds(cell) and _shape[cell.y * width + cell.x] != 0


## You are on `cell`: puts its room on the map. True if it is new.
func enter(cell: Vector2i) -> bool:
	if not _in_bounds(cell) or is_seen(cell):
		return false
	var room: Vector2i = room_of(cell)
	_seen[room] = true
	var joins: Dictionary[Vector2i, Array] = { }
	for slot: Vector2i in _slots_of(room):
		_add_floor(slot)
		_trace(slot, joins)
	_chain(joins)
	revision += 1
	return true


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func _slots_of(room: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for slot: Vector2i in _origins:
		if _origins[slot] == room:
			found.append(slot)
	if found.is_empty():
		found.append(room)
	return found


## Fills in every small patch you cannot walk on that touches no other room.
func _leave_out_small() -> void:
	var done := PackedByteArray()
	done.resize(open.size())
	for start: int in open.size():
		if open[start] != 0 or done[start] != 0:
			continue
		var patch: PackedInt32Array = _patch_from(start, done)
		if patch.size() < SMALL and _is_inside_a_room(patch):
			for i: int in patch:
				_shape[i] = 1


func _patch_from(start: int, done: PackedByteArray) -> PackedInt32Array:
	var patch := PackedInt32Array([start])
	done[start] = 1
	var at: int = 0
	while at < patch.size():
		var cell := Vector2i(patch[at] % width, patch[at] / width)
		at += 1
		for side: Vector2i in SIDES:
			var next: Vector2i = cell + side
			var i: int = next.y * width + next.x
			if _in_bounds(next) and open[i] == 0 and done[i] == 0:
				done[i] = 1
				patch.append(i)
	return patch


func _is_inside_a_room(patch: PackedInt32Array) -> bool:
	for i: int in patch:
		var cell := Vector2i(i % width, i / width)
		for side: Vector2i in SIDES:
			if not _in_bounds(cell + side) or room_of(cell + side) != room_of(cell):
				return false
	return true


func _add_floor(slot: Vector2i) -> void:
	var from: Vector2i = slot * ChunkDef.SLOT
	for y: int in range(from.y, from.y + ChunkDef.SLOT):
		var start: int = -1
		for x: int in range(from.x, from.x + ChunkDef.SLOT + 1):
			var on: bool = x < from.x + ChunkDef.SLOT and is_floor(Vector2i(x, y))
			if on and start < 0:
				start = x
			elif not on and start >= 0:
				floors.append(Rect2(start, y, x - start, 1))
				start = -1


## Adds the line in and round `slot` to `joins`: point -> the points it goes to, in
## half tiles. What a neighbour already drew is left alone.
func _trace(slot: Vector2i, joins: Dictionary[Vector2i, Array]) -> void:
	var from: Vector2i = slot * ChunkDef.SLOT - Vector2i.ONE
	for y: int in range(from.y, from.y + ChunkDef.SLOT + 1):
		for x: int in range(from.x, from.x + ChunkDef.SLOT + 1):
			var at := Vector2i(x, y)
			if _traced.has(at):
				continue
			var which: int = 0
			var seen: bool = false
			for k: int in CORNERS.size():
				if is_floor(at + CORNERS[k]):
					which |= 1 << k
					seen = seen or is_seen(at + CORNERS[k])
			if not seen:
				continue
			_traced[at] = true
			for pair: Array in JOINS[which]:
				_join(joins, at * 2 + MIDDLES[pair[0]], at * 2 + MIDDLES[pair[1]])


static func _join(joins: Dictionary[Vector2i, Array], a: Vector2i, b: Vector2i) -> void:
	joins.get_or_add(a, []).append(b)
	joins.get_or_add(b, []).append(a)


## Turns the loose joins into long lines: the open-ended ones first, then the rings.
func _chain(joins: Dictionary[Vector2i, Array]) -> void:
	for ends_only: bool in [true, false]:
		for start: Vector2i in joins.keys():
			while not joins[start].is_empty() and (not ends_only or joins[start].size() == 1):
				lines.append(_follow(joins, start))


static func _follow(joins: Dictionary[Vector2i, Array], start: Vector2i) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(start) * 0.5])
	var at: Vector2i = start
	var way := Vector2i.ZERO
	while not joins[at].is_empty():
		var next: Vector2i = joins[at].pop_back()
		joins[next].erase(at)
		# Straight on: the last point moves up, so a long wall is two points.
		if next - at == way:
			line.remove_at(line.size() - 1)
		line.append(Vector2(next) * 0.5)
		way = next - at
		at = next
	return line
