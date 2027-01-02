class_name ChunkPlacer
extends RefCounted
## Fills a planned level with chunks (Stage 4 plan D2, D3): plain rooms may
## grow into a multi-slot chunk, every slot gets a chunk of its kind and
## biome whose doors include the ones it needs (picked by weight, exact door
## matches three times as likely), the chunks are stitched into the tiles,
## unused doorways are walled off, doorways get their bulkhead ('D') or bit
## door ('B') cells and vents are carved between unlinked neighbours.
## Bulkhead doorways are narrowed (Draft 28) so a shut bulkhead funnels the
## swarm, and vents are two tiles wide so brutes fit through.

## Vents cross a slot edge at this cell along it (clear of the doorway).
const VENT_AT := 12
## Vent lines side by side (VENT_AT and the next cell along).
const VENT_WIDTH := 2
## A vent gives up if it finds no floor within this many cells of the edge.
const VENT_REACH := 15
const EXACT_BONUS := 3

var _content: LevelContent
var _rng: RandomNumberGenerator
var _level: GeneratedLevel
## Slot -> the chunk covering it, and that chunk's top-left slot.
var _chunk_of: Dictionary[Vector2i, ChunkDef] = { }


func _init(content: LevelContent, rng: RandomNumberGenerator, level: GeneratedLevel) -> void:
	_content = content
	_rng = rng
	_level = level


func place() -> PackedStringArray:
	var problems := PackedStringArray()
	for slot: Vector2i in _level.graph.slots:
		if (
			not _chunk_of.has(slot) and _can_grow(slot)
			and _rng.randf() < _content.gen.big_room_chance
		):
			_try_big(slot)
	for slot: Vector2i in _level.graph.slots:
		if not _chunk_of.has(slot):
			var chunk: ChunkDef = _pick_single(slot)
			if chunk == null:
				problems.append(
					"no chunk fits %s room %s (%s, doors %s)"
					% [
						_level.kinds[slot],
						slot,
						_level.biome_of[slot],
						",".join(_needed(slot, Vector2i.ONE)),
					]
				)
				continue
			_assign(chunk, slot)
	if not problems.is_empty():
		return problems
	_stitch()
	_mark_doorways()
	_carve_vents()
	return problems


func _can_grow(slot: Vector2i) -> bool:
	return _level.kinds[slot] == GeneratedLevel.ROOM and not _level.nests.has(slot)


## Tries the biome's big sizes, largest first, with `slot` as the top left.
func _try_big(slot: Vector2i) -> void:
	var biome: String = _level.biome_of[slot]
	for size: Vector2i in _content.big_sizes(biome):
		if not _block_free(slot, size, biome):
			continue
		var found: Array[ChunkDef] = _content.candidates(
			ChunkDef.PLAIN_ROOMS,
			biome,
			_needed(slot, size),
			size,
		)
		var chunk: ChunkDef = _weighted(found, _needed(slot, size))
		if chunk != null:
			_assign(chunk, slot)
			return


func _block_free(origin: Vector2i, size: Vector2i, biome: String) -> bool:
	for slot: Vector2i in _block(origin, size):
		if not _level.graph.has(slot) or _chunk_of.has(slot):
			return false
		if not _can_grow(slot) or _level.biome_of[slot] != biome:
			return false
	return true


static func _block(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var slots: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			slots.append(origin + Vector2i(x, y))
	return slots


## Doors a chunk at `origin` of `size` slots needs: every walked edge from
## its slots to a slot outside it, named by edge and slot index along it.
func _needed(origin: Vector2i, size: Vector2i) -> PackedStringArray:
	var needed := PackedStringArray()
	var inside: Array[Vector2i] = _block(origin, size)
	for slot: Vector2i in inside:
		for dir: String in _level.graph.walked_dirs(slot):
			if inside.has(slot + SlotGraph.DIRS[dir]):
				continue
			var along: int = slot.x - origin.x if dir == "N" or dir == "S" else slot.y - origin.y
			needed.append(ChunkDef.door_name(dir, along))
	return needed


func _pick_single(slot: Vector2i) -> ChunkDef:
	var kind: String = _level.kinds[slot]
	var biome: String = _level.biome_of[slot]
	var needed: PackedStringArray = _needed(slot, Vector2i.ONE)
	var rooms: Array[String] = [kind]
	if kind == GeneratedLevel.ROOM:
		rooms = ChunkDef.PLAIN_ROOMS
	var quest: String = ""
	if kind == GeneratedLevel.QUEST:
		quest = _level.quest_rooms.find_key(slot)
	var nest: bool = _level.nests.has(slot)
	return _weighted(_content.candidates(rooms, biome, needed, Vector2i.ONE, quest, nest), needed)


func _weighted(found: Array[ChunkDef], needed: PackedStringArray) -> ChunkDef:
	if found.is_empty():
		return null
	var weights: Array[int] = []
	var total: int = 0
	for chunk: ChunkDef in found:
		var w: int = chunk.weight * (EXACT_BONUS if chunk.doors.size() == needed.size() else 1)
		weights.append(w)
		total += w
	var roll: int = _rng.randi_range(0, total - 1)
	for k: int in found.size():
		roll -= weights[k]
		if roll < 0:
			return found[k]
	return found[-1]


func _assign(chunk: ChunkDef, origin: Vector2i) -> void:
	for slot: Vector2i in _block(origin, Vector2i(chunk.width_slots, chunk.height_slots)):
		_chunk_of[slot] = chunk
		_level.chunk_at[slot] = chunk.id
		_level.origin_of[slot] = origin


## Copies every chunk into the tiles and walls off its unused doorways.
func _stitch() -> void:
	for slot: Vector2i in _level.graph.slots:
		if _level.origin_of[slot] != slot:
			continue
		var chunk: ChunkDef = _chunk_of[slot]
		var base: Vector2i = slot * ChunkDef.SLOT
		for y: int in chunk.height():
			var row: PackedByteArray = chunk.rows[y].to_ascii_buffer()
			var from: int = (base.y + y) * _level.width + base.x
			for x: int in row.size():
				_level.cells[from + x] = row[x]
		for cell: Vector2i in chunk.plant_cells():
			_level.plants.append(base + cell)
		var needed: PackedStringArray = _needed(
			slot,
			Vector2i(chunk.width_slots, chunk.height_slots),
		)
		for door: String in chunk.doors:
			if not needed.has(door):
				for cell: Vector2i in chunk.door_cells(door.left(1), door.substr(1).to_int()):
					_level.set_char(base + cell, "#")


## Bulkhead cells on the west or north side of a bulkhead doorway; bit door
## cells on the vault's side of its doorway. None between two slots of one big
## chunk: that edge is open floor, not a doorway.
func _mark_doorways() -> void:
	for slot: Vector2i in _level.graph.slots:
		for dir: String in SlotGraph.DIRS:
			var type: String = _level.graph.edge(slot, dir)
			if _level.origin_of.get(slot) == _level.origin_of.get(slot + SlotGraph.DIRS[dir]):
				continue
			var mark: String = ""
			if type == SlotGraph.BULKHEAD and (dir == "E" or dir == "S"):
				_narrow_doorway(slot, dir)
				mark = "D"
			elif type == SlotGraph.BIT and slot == _level.vault:
				mark = "B"
			if not mark.is_empty():
				for cell: Vector2i in _edge_doorway(slot, dir):
					if _level.char_at(cell) != "#":
						_level.set_char(cell, mark)


## Walls off the doorway tiles on both sides of the edge past the bulkhead
## width, keeping the middle ones.
func _narrow_doorway(slot: Vector2i, dir: String) -> void:
	var width: int = clampi(_content.gen.bulkhead_door_width, 1, ChunkDef.DOOR_WIDTH)
	var lead: int = floori((ChunkDef.DOOR_WIDTH - width) / 2.0)
	var here: Array[Vector2i] = _edge_doorway(slot, dir)
	var there: Array[Vector2i] = _edge_doorway(slot + SlotGraph.DIRS[dir], SlotGraph.OPPOSITE[dir])
	for k: int in ChunkDef.DOOR_WIDTH:
		if k < lead or k >= lead + width:
			_level.set_char(here[k], "#")
			_level.set_char(there[k], "#")


## The doorway tiles on `slot`'s side of its `dir` edge.
static func _edge_doorway(slot: Vector2i, dir: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in ChunkDef.doorway(dir, 0, ChunkDef.SLOT, ChunkDef.SLOT):
		cells.append(GeneratedLevel.tile_of(slot, cell))
	return cells


## Each vent edge (between rooms in different chunks) becomes a line of 'v'
## through the walls on both sides of the edge, until it meets floor.
func _carve_vents() -> void:
	for slot: Vector2i in _level.graph.slots:
		for dir: String in ["E", "S"]:
			var other: Vector2i = slot + SlotGraph.DIRS[dir]
			if _level.graph.edge(slot, dir) != SlotGraph.VENT:
				continue
			if _level.origin_of[slot] == _level.origin_of[other]:
				continue
			_carve_vent(slot, dir)


## VENT_WIDTH lines side by side; all must reach floor or none is carved.
func _carve_vent(slot: Vector2i, dir: String) -> void:
	var lines: Array[Array] = []
	for k: int in VENT_WIDTH:
		var line: Array[Vector2i] = _vent_line(slot, dir, VENT_AT + k)
		if line.is_empty():
			return
		lines.append(line)
	for line: Array in lines:
		for cell: Vector2i in line:
			_level.set_char(cell, "v")
			_level.vent_cells.append(cell)


## The wall cells one vent line crosses at `at` along the edge, both sides;
## empty if either side finds no floor.
func _vent_line(slot: Vector2i, dir: String, at: int) -> Array[Vector2i]:
	var step: Vector2i = SlotGraph.DIRS[dir]
	var across: Vector2i = Vector2i(0, at) if dir == "E" else Vector2i(at, 0)
	var last: Vector2i = slot * ChunkDef.SLOT + across + step * (ChunkDef.SLOT - 1)
	var near: Array[Vector2i] = _vent_run(last, -step)
	var far: Array[Vector2i] = _vent_run(last + step, step)
	if near.is_empty() or far.is_empty():
		return []
	return near + far


## Wall cells from `start` stepping by `step` until floor; empty if no floor
## within VENT_REACH or something other than wall is in the way.
func _vent_run(start: Vector2i, step: Vector2i) -> Array[Vector2i]:
	var run: Array[Vector2i] = []
	var cell: Vector2i = start
	for k: int in VENT_REACH:
		var ch: String = _level.char_at(cell)
		if ChunkDef.WALKABLE.contains(ch):
			return run
		if ch != "#":
			return []
		run.append(cell)
		cell += step
	return []
