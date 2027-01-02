class_name GeneratedLevel
extends RefCounted
## A level the generator built: its tiles in the LevelLayout legend, plus
## what the generator decided per slot (kind, biome, chunk) for the raid,
## the hulk picker's map and the tests. Rooms of a multi-slot chunk share
## its chunk id.

const DOCK := "dock"
const POD := "pod"
const VAULT := "vault"
const QUEST := "quest"
const ROOM := "room"

var hulk: HulkDef
var graph: SlotGraph
var width: int = 0
var height: int = 0
## One ASCII byte per tile, row by row.
var cells := PackedByteArray()
var dock := Vector2i.ZERO
var kinds: Dictionary[Vector2i, String] = { }
var biome_of: Dictionary[Vector2i, String] = { }
var pods: Array[Vector2i] = []
var nests: Array[Vector2i] = []
var vault := Vector2i(-1, -1)
## Quest id -> the slot of its room.
var quest_rooms: Dictionary[String, Vector2i] = { }
## Tile -> quest item id lying there.
var quest_items: Dictionary[Vector2i, String] = { }
## Where the hulk's prize stands (PrizeSpot), or (-1, -1), and the floor tiles
## on the edge of its room: the ways out.
var prize_cell := Vector2i(-1, -1)
var prize_gates: Array[Vector2i] = []
## Tiles with tall plants (the Biodome; PlantSpot).
var plants: Array[Vector2i] = []
## The hulk's machines (MachineSpot).
var machines: Array[MachineSite] = []
## Slot -> chunk id; and the top-left slot of the chunk covering it.
var chunk_at: Dictionary[Vector2i, String] = { }
var origin_of: Dictionary[Vector2i, Vector2i] = { }
## Vent tiles carved between slots.
var vent_cells: Array[Vector2i] = []
## Which retry (0 = first try) built it; problems if every try failed.
var attempt: int = 0
var problems := PackedStringArray()


func setup(size_slots: Vector2i) -> void:
	width = size_slots.x * ChunkDef.SLOT
	height = size_slots.y * ChunkDef.SLOT
	cells.resize(width * height)
	cells.fill("#".unicode_at(0))


## Tiles only, from rows (tests of the checks); no graph or slots.
static func from_rows(rows: PackedStringArray) -> GeneratedLevel:
	var level := GeneratedLevel.new()
	level.width = rows[0].length() if not rows.is_empty() else 0
	level.height = rows.size()
	level.cells = "".join(rows).to_ascii_buffer()
	return level


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func char_at(cell: Vector2i) -> String:
	if not in_bounds(cell):
		return "#"
	return char(cells[cell.y * width + cell.x])


func set_char(cell: Vector2i, ch: String) -> void:
	if in_bounds(cell):
		cells[cell.y * width + cell.x] = ch.unicode_at(0)


## 1 for the byte of each of `marks`, for loops that read every tile.
func marks_table(marks: String) -> PackedByteArray:
	var table := PackedByteArray()
	table.resize(256)
	for code: int in marks.to_ascii_buffer():
		table[code] = 1
	return table


func rows() -> PackedStringArray:
	var out := PackedStringArray()
	for y: int in height:
		out.append(cells.slice(y * width, (y + 1) * width).get_string_from_ascii())
	return out


static func slot_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(cell.x / float(ChunkDef.SLOT)), floori(cell.y / float(ChunkDef.SLOT)))


## The tile at `local` inside `slot`.
static func tile_of(slot: Vector2i, local: Vector2i) -> Vector2i:
	return slot * ChunkDef.SLOT + local


## The biome of the slot holding `cell`, or "" outside the rooms.
func biome_at(cell: Vector2i) -> String:
	return biome_of.get(slot_of(cell), "")


## The id of the prize this level must hold, or "" (tiles alone have no hulk).
func hulk_prize() -> String:
	return hulk.prize if hulk != null else ""


func room_count() -> int:
	return graph.slots.size() if graph != null else 0


## A stable fingerprint of the tiles (the same seed must give the same one).
func checksum() -> int:
	return hash(cells)
