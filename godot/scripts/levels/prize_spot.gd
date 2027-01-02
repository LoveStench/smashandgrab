class_name PrizeSpot
extends RefCounted
## Where the hulk's prize stands (DESIGN §5, Draft 68): in a plain room of the
## prize's biome, well in from the dock, on clear floor you can walk to. Runs
## last and from its own random stream, so a level is the same with or without
## it but for the few creatures it moves out of the way. Pure and seeded.

## The prize needs this many tiles free on each side of its middle.
const ROOM := 1
## Marks a prize may take the place of, besides sleepers: floor, horde spawn
## points and boxes.
const FREE := ".SCL"


static func place(content: LevelContent, level: GeneratedLevel) -> void:
	var prize: PrizeDef = content.prizes.prizes.get(level.hulk.prize)
	if prize == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash([level.hulk.level_seed, "prize spot"]))
	var dock: Vector2i = _find(level, "P")
	var foot: PackedByteArray = LevelCheck.reach(level, dock, LevelCheck.FOOT_BLOCKS)
	for slot: Vector2i in _rooms(level, prize.biome, rng):
		var spots: Array[Vector2i] = _spots_in(level, slot, foot)
		if spots.is_empty():
			continue
		level.prize_cell = spots[rng.randi_range(0, mini(spots.size(), 6) - 1)]
		_clear(level, level.prize_cell)
		if prize.id == PrizeDef.SEED:
			level.prize_gates = RaidVines.all_gates(level)
		else:
			level.prize_gates = gates(level, slot)
		return


## Plain rooms, best first: in the prize's biome and in the far half, then
## in the biome, then any far one, then any; one with a nest only if no other
## as good will do.
static func _rooms(
	level: GeneratedLevel,
	biome: String,
	rng: RandomNumberGenerator,
) -> Array[Vector2i]:
	var steps: Dictionary[Vector2i, int] = level.graph.distances([level.dock])
	var furthest: int = 1
	for slot: Vector2i in steps:
		furthest = maxi(furthest, steps[slot])
	var scored: Array[Vector3] = []
	for slot: Vector2i in level.graph.slots:
		if level.kinds[slot] != GeneratedLevel.ROOM:
			continue
		var worse: float = 0.0 if level.biome_of[slot] == biome else 2.0
		worse += 0.0 if steps.get(slot, 0) * 2 >= furthest else 1.0
		worse += 0.5 if level.nests.has(slot) else 0.0
		scored.append(Vector3(worse + rng.randf() * 0.4, slot.x, slot.y))
	scored.sort()
	var rooms: Array[Vector2i] = []
	for entry: Vector3 in scored:
		rooms.append(Vector2i(int(entry.y), int(entry.z)))
	return rooms


## Tiles of `slot` with room for a prize, nearest its middle first.
static func _spots_in(
	level: GeneratedLevel,
	slot: Vector2i,
	foot: PackedByteArray,
) -> Array[Vector2i]:
	var middle := Vector2.ONE * (ChunkDef.SLOT - 1) * 0.5
	var found: Array[Vector3] = []
	for y: int in range(2, ChunkDef.SLOT - 2):
		for x: int in range(2, ChunkDef.SLOT - 2):
			var cell: Vector2i = GeneratedLevel.tile_of(slot, Vector2i(x, y))
			if foot[cell.y * level.width + cell.x] == 1 and _is_free(level, cell):
				found.append(Vector3(Vector2(x, y).distance_squared_to(middle), cell.x, cell.y))
	found.sort()
	var spots: Array[Vector2i] = []
	for entry: Vector3 in found:
		spots.append(Vector2i(int(entry.y), int(entry.z)))
	return spots


static func _is_free(level: GeneratedLevel, middle: Vector2i) -> bool:
	for y: int in range(-ROOM, ROOM + 1):
		for x: int in range(-ROOM, ROOM + 1):
			var cell: Vector2i = middle + Vector2i(x, y)
			var mark: String = level.char_at(cell)
			var creature: bool = LevelLayout.ENEMY_CHARS.has(mark) and mark != "N"
			if level.quest_items.has(cell) or not (creature or FREE.contains(mark)):
				return false
	return true


static func _clear(level: GeneratedLevel, middle: Vector2i) -> void:
	for y: int in range(-ROOM, ROOM + 1):
		for x: int in range(-ROOM, ROOM + 1):
			var cell: Vector2i = middle + Vector2i(x, y)
			if level.char_at(cell) != "S":
				level.set_char(cell, ".")


## Every way out of the room on `slot`: the tiles on its chunk's edge that are
## neither wall nor vent (which is shut to you as it is).
static func gates(level: GeneratedLevel, slot: Vector2i) -> Array[Vector2i]:
	var box: Rect2i = room_box(level, slot)
	var found: Array[Vector2i] = []
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var edge: bool = x == box.position.x or x == box.end.x - 1
			edge = edge or y == box.position.y or y == box.end.y - 1
			if edge and not "#v".contains(level.char_at(Vector2i(x, y))):
				found.append(Vector2i(x, y))
	return found


## The tiles of the chunk that covers `slot`.
static func room_box(level: GeneratedLevel, slot: Vector2i) -> Rect2i:
	var origin: Vector2i = level.origin_of.get(slot, slot)
	var box := Rect2i(origin, Vector2i.ONE)
	for other: Vector2i in level.origin_of:
		if level.origin_of[other] == origin:
			box = box.merge(Rect2i(other, Vector2i.ONE))
	return Rect2i(box.position * ChunkDef.SLOT, box.size * ChunkDef.SLOT)


static func _find(level: GeneratedLevel, mark: String) -> Vector2i:
	var at: int = level.cells.find(mark.unicode_at(0))
	return Vector2i(at % level.width, floori(float(at) / level.width))
