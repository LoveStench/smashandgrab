class_name ChunkDef
extends RefCounted
## One authored chunk from data/chunks (Stage 4 plan D1, D3, D4): tags and a
## drawing in the LevelLayout legend. A chunk covers whole slots of SLOT x SLOT
## tiles; its doorways are DOOR_WIDTH cells at DOOR_FROM on a slot edge, so any
## two chunks fit together. Doors it lists are open floor on the edge; the
## generator walls off the ones a level does not use. It marks spots the
## generator fills from budgets:
##   'e' sleeper spot  'n' nest spot  'c' container spot  'm' vending spot
##   (a machine is one cell)
##   's' horde spawn point  'v' vent (the swarm walks it, the player cannot)
##   'Q' quest item spot (quest chunks)  'P' dock start  'O' life pod (the
##   floor in front of the wall it is set into)
## plus '#' wall, '.' floor and '~' gap. Doors are written edge + slot index
## along that edge, left to right or top to bottom ("N0", "E1"); "N" means "N0".
## "plants" (the Biodome) lists boxes of tall plants, [x, y, w, h] in tiles: they
## stand on the floor and the sleeper spots inside them.

const SLOT := 16
const DOOR_FROM := 6
const DOOR_WIDTH := 4
const MAX_SLOTS := 3
const EDGES: Array[String] = ["N", "E", "S", "W"]
## Room kinds. hall, corridor and nest fill plain slots; the others are placed
## by the generator for a purpose.
const ROOMS: Array[String] = ["dock", "pod", "hall", "corridor", "nest", "vault", "quest"]
const PLAIN_ROOMS: Array[String] = ["hall", "corridor", "nest"]
const MARKS := "#.~vencmsQPO"
## Cells a walker can stand on (spots are floor once filled).
const WALKABLE := ".encmsQPO"
## Cells that stop a ground walker for the width rule: wall, gap and a
## vending spot.
const BLOCKING := "#~m"
## Marks that plants may stand on.
const PLANTABLE := ".es"
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"biomes": { "type": TYPE_ARRAY, "min_items": 1 },
	"room": { "type": TYPE_STRING, "values": ROOMS },
	"slots": { "type": TYPE_ARRAY, "min_items": 2 },
	"doors": { "type": TYPE_ARRAY, "min_items": 1 },
	"weight": { "type": TYPE_INT, "min": 1.0, "max": 100.0 },
	"rows": { "type": TYPE_ARRAY, "min_items": 1 },
	"quest": { "type": TYPE_STRING, "optional": true },
	"plants": { "type": TYPE_ARRAY, "optional": true },
}

var id: String = ""
var biomes := PackedStringArray()
var room: String = "hall"
var width_slots: int = 1
var height_slots: int = 1
## Normalised door names ("N0", "E1", ...).
var doors := PackedStringArray()
var weight: int = 1
var rows := PackedStringArray()
var quest: String = ""
var plants: Array = []


static func from_dict(data: Dictionary) -> ChunkDef:
	var def := ChunkDef.new()
	def.id = str(data.get("id", ""))
	for biome: Variant in data.get("biomes", []):
		def.biomes.append(str(biome))
	def.room = str(data.get("room", "hall"))
	var slots: Array = data.get("slots", [1, 1])
	if slots.size() >= 2:
		def.width_slots = int(slots[0])
		def.height_slots = int(slots[1])
	for door: Variant in data.get("doors", []):
		def.doors.append(normalise_door(str(door)))
	def.weight = int(data.get("weight", 1))
	for row: Variant in data.get("rows", []):
		def.rows.append(str(row))
	def.quest = str(data.get("quest", ""))
	def.plants = data.get("plants", [])
	return def


## "N" -> "N0"; anything else unchanged.
static func normalise_door(door: String) -> String:
	return door + "0" if door.length() == 1 else door


static func door_name(edge: String, index: int) -> String:
	return "%s%d" % [edge, index]


func width() -> int:
	return width_slots * SLOT


func height() -> int:
	return height_slots * SLOT


func has_door(edge: String, index: int) -> bool:
	return doors.has(door_name(edge, index))


## Slots along an edge (N and S run along the width).
func edge_length(edge: String) -> int:
	return width_slots if edge == "N" or edge == "S" else height_slots


## The DOOR_WIDTH cells of doorway `index` on `edge`, in chunk cells.
func door_cells(edge: String, index: int) -> Array[Vector2i]:
	return ChunkDef.doorway(edge, index, width(), height())


## Doorway cells for a box of w x h cells (also used on whole levels).
static func doorway(edge: String, index: int, w: int, h: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for k: int in DOOR_WIDTH:
		var along: int = index * SLOT + DOOR_FROM + k
		match edge:
			"N":
				cells.append(Vector2i(along, 0))
			"S":
				cells.append(Vector2i(along, h - 1))
			"W":
				cells.append(Vector2i(0, along))
			"E":
				cells.append(Vector2i(w - 1, along))
	return cells


func char_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return "#"
	return rows[cell.y][cell.x]


## Cells holding `mark`, in reading order.
func cells_of(mark: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] == mark:
				found.append(Vector2i(x, y))
	return found


## The tiles tall plants stand on.
func plant_cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for box: Variant in plants:
		for y: int in int(box[3]):
			for x: int in int(box[2]):
				var cell := Vector2i(int(box[0]) + x, int(box[1]) + y)
				if PLANTABLE.contains(char_at(cell)) and not found.has(cell):
					found.append(cell)
	return found


func count_of(mark: String) -> int:
	return cells_of(mark).size()


## Every structural problem with this chunk; empty means it fits the format.
func check() -> PackedStringArray:
	var problems := PackedStringArray()
	if width_slots < 1 or height_slots < 1 or width_slots > MAX_SLOTS or height_slots > MAX_SLOTS:
		problems.append("slots must be 1-%d by 1-%d" % [MAX_SLOTS, MAX_SLOTS])
		return problems
	problems.append_array(_check_size())
	if not problems.is_empty():
		return problems
	problems.append_array(_check_marks())
	problems.append_array(_check_doors())
	problems.append_array(_check_edges())
	problems.append_array(_check_reachable())
	problems.append_array(_check_narrow())
	problems.append_array(_check_room())
	problems.append_array(_check_plants())
	return problems


func _check_size() -> PackedStringArray:
	var problems := PackedStringArray()
	if rows.size() != height():
		problems.append(
			"needs %d rows for %d slot(s) high (has %d)" % [height(), height_slots, rows.size()]
		)
	for y: int in rows.size():
		if rows[y].length() != width():
			problems.append("row %d must be %d wide (is %d)" % [y, width(), rows[y].length()])
	return problems


func _check_marks() -> PackedStringArray:
	var problems := PackedStringArray()
	for y: int in rows.size():
		for x: int in rows[y].length():
			if not MARKS.contains(rows[y][x]):
				problems.append("row %d col %d: unknown mark '%s'" % [y, x, rows[y][x]])
	return problems


func _check_doors() -> PackedStringArray:
	var problems := PackedStringArray()
	for door: String in doors:
		var edge: String = door.left(1)
		var index: int = door.substr(1).to_int()
		if not EDGES.has(edge) or not door.substr(1).is_valid_int():
			problems.append("door '%s' must be N, E, S or W plus a slot index" % door)
		elif index < 0 or index >= edge_length(edge):
			problems.append("door '%s' is past the chunk's %s edge" % [door, edge])
	return problems


## Listed doorways are open floor; every other edge cell is wall.
func _check_edges() -> PackedStringArray:
	var problems := PackedStringArray()
	var open: Dictionary[Vector2i, bool] = { }
	for edge: String in EDGES:
		for index: int in edge_length(edge):
			if has_door(edge, index):
				for cell: Vector2i in door_cells(edge, index):
					open[cell] = true
	for cell: Vector2i in _edge_cells():
		var ch: String = char_at(cell)
		if open.has(cell) and ch != ".":
			problems.append("doorway cell %s must be floor '.' (is '%s')" % [cell, ch])
		elif not open.has(cell) and ch != "#":
			problems.append("edge cell %s must be wall '#' (no door there; is '%s')" % [cell, ch])
	return problems


func _edge_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in width():
		cells.append(Vector2i(x, 0))
		cells.append(Vector2i(x, height() - 1))
	for y: int in range(1, height() - 1):
		cells.append(Vector2i(0, y))
		cells.append(Vector2i(width() - 1, y))
	return cells


## Every walkable cell is reachable on foot from every other (so walling off
## an unused door strands nothing).
func _check_reachable() -> PackedStringArray:
	var walkable: Array[Vector2i] = []
	for y: int in rows.size():
		for x: int in rows[y].length():
			if WALKABLE.contains(rows[y][x]):
				walkable.append(Vector2i(x, y))
	if walkable.is_empty():
		return PackedStringArray(["has no floor"])
	var seen: Dictionary[Vector2i, bool] = { walkable[0]: true }
	var stack: Array[Vector2i] = [walkable[0]]
	while not stack.is_empty():
		var cell: Vector2i = stack.pop_back()
		for step: Vector2i in FlowField.ORTHOGONALS:
			var next: Vector2i = cell + step
			if not seen.has(next) and WALKABLE.contains(char_at(next)):
				seen[next] = true
				stack.append(next)
	if seen.size() == walkable.size():
		return PackedStringArray()
	for cell: Vector2i in walkable:
		if not seen.has(cell):
			return PackedStringArray(
				["floor at %s cannot be reached on foot from %s" % [cell, walkable[0]]]
			)
	return PackedStringArray()


## True if `cell` is pinched: blocked on both sides across, or on both sides
## along (a one-tile passage, notch or ledge). `blocks` takes a cell.
static func is_pinched(cell: Vector2i, blocks: Callable) -> bool:
	if blocks.call(cell + Vector2i.LEFT) and blocks.call(cell + Vector2i.RIGHT):
		return true
	return blocks.call(cell + Vector2i.UP) and blocks.call(cell + Vector2i.DOWN)


## Passages are at least two tiles wide (Draft 28): brutes are 40 px across
## and stick in one-tile gaps. Vents and spots count as open. Every edge
## cell counts as wall, doorways too: a level walls off the doorways it does
## not use and narrows bulkhead doorways, so the inside must work either way.
func _check_narrow() -> PackedStringArray:
	var problems := PackedStringArray()
	for y: int in range(1, rows.size() - 1):
		for x: int in range(1, rows[y].length() - 1):
			var cell := Vector2i(x, y)
			if not _blocks(cell) and ChunkDef.is_pinched(cell, _blocks):
				problems.append(
					"floor at %s is a one-tile passage (passages must be 2 tiles wide)" % cell
				)
	return problems


func _blocks(cell: Vector2i) -> bool:
	if cell.y <= 0 or cell.y >= rows.size() - 1 or cell.x <= 0 or cell.x >= width() - 1:
		return true
	return BLOCKING.contains(rows[cell.y][cell.x])


## Each box is four whole numbers and lies inside the walls.
func _check_plants() -> PackedStringArray:
	var problems := PackedStringArray()
	var inside := Rect2i(1, 1, width() - 2, height() - 2)
	for box: Variant in plants:
		if typeof(box) != TYPE_ARRAY or (box as Array).size() != 4:
			problems.append("plants %s must be [x, y, w, h]" % [box])
		elif (
			int(box[2]) < 1 or int(box[3]) < 1
			or not inside.encloses(Rect2i(int(box[0]), int(box[1]), int(box[2]), int(box[3])))
		):
			problems.append("plants %s must lie inside the walls" % [box])
	return problems


## Marks only some rooms may carry, and what each purpose room needs.
func _check_room() -> PackedStringArray:
	var problems := PackedStringArray()
	var need := { "P": "dock", "O": "pod", "Q": "quest" }
	for mark: String in need:
		var n: int = count_of(mark)
		if room == need[mark] and n != 1:
			problems.append("a %s chunk needs exactly one '%s' (has %d)" % [room, mark, n])
		elif room != need[mark] and n > 0:
			problems.append("'%s' belongs only in %s chunks" % [mark, need[mark]])
	if room == "quest" and quest.is_empty():
		problems.append("a quest chunk must name its quest")
	if room != "quest" and not quest.is_empty():
		problems.append("only quest chunks name a quest")
	if room == "nest" and count_of("n") == 0:
		problems.append("a nest chunk needs at least one nest spot 'n'")
	if room == "vault" and count_of("c") < 3:
		problems.append("a vault chunk needs at least three container spots 'c'")
	if room == "pod" and (doors.size() != 1 or width_slots != 1 or height_slots != 1):
		problems.append("a pod chunk must be one slot with one door (a dead end)")
	if room == "dock" and (width_slots != 1 or height_slots != 1):
		problems.append("a dock chunk must be one slot")
	return problems
