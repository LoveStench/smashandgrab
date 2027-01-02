class_name MachineSpot
extends RefCounted
## Where the hulk's machines stand (DESIGN §8, Draft 86): in plain rooms away
## from the dock, the prize and the nests, on clear floor. One to a room, but a
## hauler may pass through a room that has another. A hulk with no place for one
## goes without. Runs after PrizeSpot from its own random stream. Pure and seeded.

## Besides sleepers, what a machine may be put on: floor and horde spawn points.
const FREE := ".S"
## The hauler's lane: the rail with a free tile on each side.
const LANE := 4
const RAIL := 2
## The coil stands in the middle of a clear square this wide.
const COIL_ROOM := 4
const MAW := 3
## The boom's post is a tile; nothing solid may stand within its reach of it.
const BOOM_EDGE := 5
## The maw keeps this far from its room's edge, so it never fills a doorway.
const MAW_EDGE := 3

var _level: GeneratedLevel
var _defs: Dictionary[String, MachineDef]
var _rng := RandomNumberGenerator.new()
## The slots machines may stand in.
var _rooms: Dictionary[Vector2i, bool] = { }
## 1 for each free tile of those rooms, row by row: the searches read every tile
## many times over. Clearing a sleeper away leaves its tile free.
var _open := PackedByteArray()


static func place(content: LevelContent, level: GeneratedLevel) -> void:
	if content.machines.is_empty() or level.graph == null:
		return
	MachineSpot.new(content, level)._place_all(content.gen.machines_for(level.room_count()))


func _init(content: LevelContent, level: GeneratedLevel) -> void:
	_level = level
	_defs = content.machines
	_rng.seed = absi(hash([level.hulk.level_seed, "machine spot"]))
	var steps: Dictionary[Vector2i, int] = level.graph.distances([level.dock])
	var shut: Array[Vector2i] = level.nests.duplicate()
	if level.prize_cell.x >= 0:
		shut.append(GeneratedLevel.slot_of(level.prize_cell))
	for slot: Vector2i in level.graph.slots:
		if level.kinds[slot] == GeneratedLevel.ROOM and steps.get(slot, 0) > 1:
			if not shut.has(slot):
				_rooms[slot] = true
	_open = _open_tiles()


func _place_all(most: int) -> void:
	_place_hauler()
	var order: Array[Vector2i] = _shuffled_rooms()
	var used: Dictionary[Vector2i, bool] = { }
	var count: int = 0
	var seen: Dictionary[String, bool] = { }
	# One for each biome first, then wherever there is room.
	for first_round: bool in [true, false]:
		for slot: Vector2i in order:
			var biome: String = _level.biome_of[slot]
			if count >= most:
				return
			if used.has(slot) or (first_round and seen.has(biome)):
				continue
			if _place_in(slot, biome):
				used[slot] = true
				seen[biome] = true
				count += 1


func _shuffled_rooms() -> Array[Vector2i]:
	var order: Array[Vector2i] = _rooms.keys()
	order.sort()
	for k: int in range(order.size() - 1, 0, -1):
		var other: int = _rng.randi_range(0, k)
		var held: Vector2i = order[k]
		order[k] = order[other]
		order[other] = held
	return order


## The machine that belongs in this biome. False if the room has no place for it.
func _place_in(slot: Vector2i, biome: String) -> bool:
	var site: MachineSite = null
	if _is_for(MachineDef.FIRE_PIPE, biome):
		site = _fire_pipe_in(slot)
	elif _is_for(MachineDef.ARC_COIL, biome):
		site = _arc_coil_in(slot)
	elif _is_for(MachineDef.MAW, biome):
		site = _maw_in(slot)
	elif _is_for(MachineDef.BOOM, biome):
		site = _boom_in(slot)
	if site == null:
		return false
	_add(site)
	return true


func _is_for(id: String, biome: String) -> bool:
	return _defs.has(id) and _defs[id].biome == biome


func _add(site: MachineSite) -> void:
	site.offset = _rng.randf()
	_level.machines.append(site)
	_clear(site.box)


## A doorway: the four open tiles on the room's edge, walls on both sides and
## free floor behind.
func _fire_pipe_in(slot: Vector2i) -> MachineSite:
	var found: Array[MachineSite] = []
	var corner: Vector2i = slot * ChunkDef.SLOT
	var last: int = ChunkDef.SLOT - 1
	for edge: int in [0, last]:
		var inward: int = 1 if edge == 0 else -1
		for vertical: bool in [false, true]:
			var along := Vector2i(0, 1) if vertical else Vector2i(1, 0)
			var across := Vector2i(1, 0) if vertical else Vector2i(0, 1)
			var from: Vector2i = corner + across * edge + along * ChunkDef.DOOR_FROM
			var size: Vector2i = along * (ChunkDef.DOOR_WIDTH - 1) + Vector2i.ONE
			var box := Rect2i(from, size)
			var sides: Array[Vector2i] = [from - along, from + along * ChunkDef.DOOR_WIDTH]
			if sides.any(_is_open) or not _is_clear(box):
				continue
			if not _is_clear(Rect2i(from + across * inward, size)) or _is_taken(box):
				continue
			var site: MachineSite = MachineSite.make(MachineDef.FIRE_PIPE, box, vertical)
			site.valve = _valve_by(sides)
			found.append(site)
	return found[_rng.randi_range(0, found.size() - 1)] if not found.is_empty() else null


## The first wall beside the doorway whose front we see.
func _valve_by(walls: Array[Vector2i]) -> Vector2i:
	for cell: Vector2i in walls:
		if _level.char_at(cell) == "#" and _is_open(cell + Vector2i.DOWN):
			return cell
	return MachineSite.NOWHERE


func _is_open(cell: Vector2i) -> bool:
	return _level.char_at(cell) != "#"


## The clear square with the fewest sleepers in reach.
func _arc_coil_in(slot: Vector2i) -> MachineSite:
	var best: MachineSite = null
	var fewest: float = INF
	var sleepers: Array[Vector2i] = _sleepers_round(slot)
	for y: int in range(1, ChunkDef.SLOT - COIL_ROOM):
		for x: int in range(1, ChunkDef.SLOT - COIL_ROOM):
			var from: Vector2i = GeneratedLevel.tile_of(slot, Vector2i(x, y))
			if not _is_clear(Rect2i(from, Vector2i.ONE * COIL_ROOM)):
				continue
			var box := Rect2i(from + Vector2i.ONE, Vector2i.ONE * 2)
			if _is_taken(box.grow(1)):
				continue
			var count: float = _in_reach(sleepers, box).size() + _rng.randf()
			if count < fewest:
				fewest = count
				best = MachineSite.make(MachineDef.ARC_COIL, box)
	if best != null:
		for cell: Vector2i in _in_reach(sleepers, best.box):
			_level.set_char(cell, ".")
	return best


## How far a coil reaches, in tiles.
func _coil_reach() -> float:
	return _defs[MachineDef.ARC_COIL].radius / RoomGrid.TILE + 0.5


## Every sleeping creature that a coil somewhere in this room could hit.
func _sleepers_round(slot: Vector2i) -> Array[Vector2i]:
	var room := Rect2i(slot * ChunkDef.SLOT, Vector2i.ONE * ChunkDef.SLOT)
	var around: Rect2i = room.grow(ceili(_coil_reach()))
	var found: Array[Vector2i] = []
	for y: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			if _is_sleeper(_level.char_at(Vector2i(x, y))):
				found.append(Vector2i(x, y))
	return found


## Those of `sleepers` that the coil in `box` would hit.
func _in_reach(sleepers: Array[Vector2i], box: Rect2i) -> Array[Vector2i]:
	var reach: float = _coil_reach()
	var middle: Vector2 = Vector2(box.get_center()) - Vector2.ONE * 0.5
	return sleepers.filter(
		func(cell: Vector2i) -> bool:
			return Vector2(cell).distance_to(middle) <= reach,
	)


func _maw_in(slot: Vector2i) -> MachineSite:
	var found: Array[Rect2i] = []
	for y: int in range(MAW_EDGE, ChunkDef.SLOT - MAW_EDGE - MAW + 1):
		for x: int in range(MAW_EDGE, ChunkDef.SLOT - MAW_EDGE - MAW + 1):
			var from: Vector2i = GeneratedLevel.tile_of(slot, Vector2i(x, y))
			var box := Rect2i(from, Vector2i.ONE * MAW)
			if _is_clear(box) and not _is_taken(box):
				found.append(box)
	if found.is_empty():
		return null
	return MachineSite.make(MachineDef.MAW, found[_rng.randi_range(0, found.size() - 1)])


## The tile furthest from where the blades would meet sleepers, with nothing in
## their way. Those they would still meet are cleared; the ones close in, under
## the arm, may stay.
func _boom_in(slot: Vector2i) -> MachineSite:
	var def: MachineDef = _defs[MachineDef.BOOM]
	var solid: Array[Vector2i] = []
	var sleepers: Array[Vector2i] = []
	_sort_round(slot, ceili(def.radius / RoomGrid.TILE) + 1 - BOOM_EDGE, solid, sleepers)
	var best: MachineSite = null
	var met: Array[Vector2i] = []
	var fewest: float = INF
	for y: int in range(BOOM_EDGE, ChunkDef.SLOT - BOOM_EDGE):
		for x: int in range(BOOM_EDGE, ChunkDef.SLOT - BOOM_EDGE):
			var post: Vector2i = GeneratedLevel.tile_of(slot, Vector2i(x, y))
			var box := Rect2i(post, Vector2i.ONE)
			if not _is_clear(box.grow(1)) or _is_taken(box):
				continue
			if not _within(solid, post, 0.0, def.radius, true).is_empty():
				continue
			var hit: Array[Vector2i] = _within(sleepers, post, def.inner, def.radius)
			var score: float = hit.size() + _rng.randf()
			if score < fewest:
				fewest = score
				met = hit
				best = MachineSite.make(MachineDef.BOOM, box)
	for cell: Vector2i in met:
		_level.set_char(cell, ".")
	return best


## Fills `solid` with what would stop the boom's arm in `slot` and `margin`
## tiles round it (walls, containers and the like; it passes over water), and
## `sleepers` with who sleeps there.
func _sort_round(
	slot: Vector2i,
	margin: int,
	solid: Array[Vector2i],
	sleepers: Array[Vector2i],
) -> void:
	for y: int in range(-margin, ChunkDef.SLOT + margin):
		for x: int in range(-margin, ChunkDef.SLOT + margin):
			var cell: Vector2i = GeneratedLevel.tile_of(slot, Vector2i(x, y))
			var mark: String = _level.char_at(cell)
			if mark == "N" or (mark != "~" and PropPlacer.blocks(mark)):
				solid.append(cell)
			elif _is_sleeper(mark):
				sleepers.append(cell)


## Those of `cells` whose middles are between `near` and `far` pixels from
## `post`, and half a tile either way. `only_first` stops at the first.
static func _within(
	cells: Array[Vector2i],
	post: Vector2i,
	near: float,
	far: float,
	only_first: bool = false,
) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell: Vector2i in cells:
		var off: float = Vector2(cell - post).length() * RoomGrid.TILE
		if off >= near - RoomGrid.TILE * 0.5 and off <= far + RoomGrid.TILE * 0.5:
			found.append(cell)
			if only_first:
				break
	return found


## The longest straight lane in the hulk that ends in a wall both ways and is
## at least half in the hauler's biome.
func _place_hauler() -> void:
	if not _defs.has(MachineDef.HAULER):
		return
	var best := Rect2i()
	var best_down: bool = false
	for down: bool in [false, true]:
		var across: int = (_level.width if down else _level.height) - LANE
		for lane: int in range(1, across):
			for box: Rect2i in _lanes(lane, down):
				var longer: int = maxi(box.size.x, box.size.y) - maxi(best.size.x, best.size.y)
				if longer > 0 or (longer == 0 and _rng.randf() < 0.3):
					best = box
					best_down = down
	if best.size == Vector2i.ZERO:
		return
	_clear(best)
	var rail: Rect2i = (
		best.grow_individual(-1, 0, -1, 0)
		if best_down
		else best.grow_individual(0, -1, 0, -1)
	)
	_add(MachineSite.make(MachineDef.HAULER, rail, best_down))


func _open_tiles() -> PackedByteArray:
	var open := PackedByteArray()
	open.resize(_level.width * _level.height)
	for slot: Vector2i in _rooms:
		var from: Vector2i = slot * ChunkDef.SLOT
		for y: int in range(from.y, from.y + ChunkDef.SLOT):
			for x: int in range(from.x, from.x + ChunkDef.SLOT):
				open[y * _level.width + x] = 1 if _is_free(Vector2i(x, y)) else 0
	return open


## Every free lane LANE wide at row (or, going down, column) `lane`.
func _lanes(lane: int, down: bool) -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	var far: int = _level.height if down else _level.width
	var along: int = _level.width if down else 1
	var side: int = 1 if down else _level.width
	var cell: int = lane * side
	var start: int = -1
	for at: int in far + 1:
		var open: bool = (
			at < far
			and _open[cell] + _open[cell + side] + _open[cell + side * 2] + _open[cell + side * 3]
			== LANE
		)
		cell += along
		if open and start < 0:
			start = at
		elif not open and start >= 0:
			var box: Rect2i = _lane_box(lane, start, at - start, down)
			if _is_good_lane(lane, start, at, down):
				found.append(box)
			start = -1
	return found


static func _lane_box(lane: int, start: int, length: int, down: bool) -> Rect2i:
	return Rect2i(lane, start, LANE, length) if down else Rect2i(start, lane, length, LANE)


func _is_good_lane(lane: int, start: int, end: int, down: bool) -> bool:
	var def: MachineDef = _defs[MachineDef.HAULER]
	if end - start < def.min_tiles:
		return false
	for at: int in [start - 1, end]:
		for k: int in range(1, 1 + RAIL):
			if _is_open(Vector2i(lane + k, at) if down else Vector2i(at, lane + k)):
				return false
	var own: int = 0
	for at: int in range(start, end):
		var cell := Vector2i(lane, at) if down else Vector2i(at, lane)
		own += 1 if _level.biome_at(cell) == def.biome else 0
	return own * 2 >= end - start


## Only for a box inside the rooms machines may stand in.
func _is_clear(box: Rect2i) -> bool:
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if _open[y * _level.width + x] == 0:
				return false
	return true


func _is_free(cell: Vector2i) -> bool:
	var mark: String = _level.char_at(cell)
	if mark == "#": # Most tiles that are not free.
		return false
	return (FREE.contains(mark) or _is_sleeper(mark)) and not _level.quest_items.has(cell)


static func _is_sleeper(mark: String) -> bool:
	return LevelLayout.ENEMY_CHARS.has(mark) and mark != "N"


## Another machine is there, or right beside it.
func _is_taken(box: Rect2i) -> bool:
	return _level.machines.any(
		func(site: MachineSite) -> bool:
			return site.box.grow(1).intersects(box),
	)


func _clear(box: Rect2i) -> void:
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if _is_sleeper(_level.char_at(Vector2i(x, y))):
				_level.set_char(Vector2i(x, y), ".")
