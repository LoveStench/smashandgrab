class_name RaidVines
extends RefCounted
## The vines the First seed grows over every doorway of the hulk (DESIGN §5,
## Draft 110). You cannot pass until you cut a way: a doorway takes so many
## slashes, or as much damage from shots, and opens as a whole. The swarm, and
## shots, slip between them. Pure: PrizeView draws them, the raid plays the cues.

var closed: bool = false
## How many slashes one doorway takes.
var cuts: int = 3
## Shot damage that counts as one slash.
var cut_damage: float = 40.0
## A cut, and a doorway that opened, until the caller clears them.
var cut_at := PackedVector2Array()
var opened_at := PackedVector2Array()

## Each doorway's tiles; the slashes it can still take; damage since the last.
var _doors: Array[Array] = []
var _left := PackedInt32Array()
var _wear := PackedFloat32Array()
var _door_of: Dictionary[Vector2i, int] = { }
var _grid: RoomGrid


func _init(tiles: Array[Vector2i], slashes: int, shot_damage: float) -> void:
	cuts = maxi(slashes, 1)
	cut_damage = maxf(shot_damage, 1.0)
	_doors = doorways(tiles)
	for door: int in _doors.size():
		for cell: Vector2i in _doors[door]:
			_door_of[cell] = door
	_left.resize(_doors.size())
	_wear.resize(_doors.size())


## Tiles side by side are one doorway.
static func doorways(tiles: Array[Vector2i]) -> Array[Array]:
	var open: Dictionary = { }
	for cell: Vector2i in tiles:
		open[cell] = true
	return LevelLayout._group(open)


## Every doorway of the level but the bit doors, which are shut already.
static func all_gates(level: GeneratedLevel) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for slot: Vector2i in level.graph.slots:
		if level.origin_of.get(slot, slot) == slot:
			tiles.append_array(PrizeSpot.gates(level, slot))
	var kept: Array[Vector2i] = []
	for door: Array in doorways(tiles):
		if not door.any(
			func(cell: Vector2i) -> bool:
				return level.char_at(cell) == "B",
		):
			kept.append_array(door)
	return kept


func count() -> int:
	return _doors.size()


## Shuts them all. A vent's own tiles are left alone.
func close(grid: RoomGrid) -> void:
	closed = true
	_grid = grid
	_left.fill(cuts)
	for cell: Vector2i in _door_of:
		grid.set_vent(cell, true)


func has(cell: Vector2i) -> bool:
	return closed and _door_of.has(cell) and _left[_door_of[cell]] > 0


## The tiles vines still cover, and how many times each was cut (0 up).
func standing() -> Dictionary[Vector2i, int]:
	var found: Dictionary[Vector2i, int] = { }
	if closed:
		for cell: Vector2i in _door_of:
			if _left[_door_of[cell]] > 0:
				found[cell] = cuts - _left[_door_of[cell]]
	return found


## Shot damage to the vines on `cell`.
func hurt(cell: Vector2i, amount: float) -> void:
	if not has(cell):
		return
	var door: int = _door_of[cell]
	_wear[door] += amount
	while _wear[door] >= cut_damage and _left[door] > 0:
		_wear[door] -= cut_damage
		_cut(door, RoomGrid.cell_center(cell))


## One slash: a cut in each doorway it meets. Returns how many.
func slash(origin: Vector2, facing: Vector2, reach: float, arc_degrees: float) -> int:
	var half_arc: float = deg_to_rad(arc_degrees) * 0.5
	var met: Dictionary[int, Vector2] = { }
	for cell: Vector2i in RaidPlants.cells_touching(origin, reach):
		if not has(cell) or met.has(_door_of[cell]):
			continue
		var at: Vector2 = RoomGrid.cell_center(cell)
		if absf(facing.angle_to(at - origin)) <= half_arc:
			met[_door_of[cell]] = at
	for door: int in met:
		_cut(door, met[door])
	return met.size()


## A blast clears every doorway it touches.
func blast(at: Vector2, radius: float) -> void:
	for cell: Vector2i in RaidPlants.cells_touching(at, radius):
		if has(cell):
			var door: int = _door_of[cell]
			_left[door] = 1
			_cut(door, RoomGrid.cell_center(cell))


func _cut(door: int, at: Vector2) -> void:
	_left[door] -= 1
	if _left[door] > 0:
		cut_at.append(at)
		return
	opened_at.append(at)
	for cell: Vector2i in _doors[door]:
		_grid.set_vent(cell, false)


func clear_events() -> void:
	cut_at.clear()
	opened_at.clear()
