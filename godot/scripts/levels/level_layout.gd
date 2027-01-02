class_name LevelLayout
extends RefCounted
## Parses a level drawn as rows of text: the test level, test rooms and every
## generated level (chunks use the same legend plus spots; see ChunkDef). Legend:
##   '#' wall   '.' floor   '~' gap (tear or water)   'P' player start
##   'D' bulkhead cell (adjacent D cells form one bulkhead, open at start)
##   'O' life pod (the floor in front of the wall it is set into)
##   'S' horde / sandbox spawn point
##   'K' roaming pack start (patrols to the nearest 'k' waypoint and back)
##   lower case (and 'N' nest): a sleeping enemy placed there (ENEMY_CHARS)
##   'C' crate, 'L' locker (CONTAINER_CHARS): a container on floor; a bigger
##   one is drawn with its char on every cell of its footprint (crates and
##   lockers are one cell; data/containers sets each footprint)
##   'H' stim, 'G' grenade (VENDING_CHARS): a vending machine,
##   one cell
##   'v' vent (the swarm walks it, the player cannot)
##   'B' bit door cell (adjacent B cells form one door, shut at start)

const ENEMY_CHARS := {
	"w": "swarmer",
	"r": "spitter",
	"f": "drifter",
	"b": "brute",
	"u": "bloater",
	"l": "lasso",
	"h": "howler",
	"q": "seeder",
	"N": "nest",
}
##   'Y' cabinet, 'X' chest, 'Z' glass locker, 'T' terminal, 'M' machine
##   (PROP_CHARS): biome props, containers that stay solid once broken
const PROP_CHARS := {
	"Y": "cabinet",
	"X": "chest",
	"Z": "glass_locker",
	"T": "terminal",
	"M": "machine",
}
const CONTAINER_CHARS := {
	"C": "crate",
	"L": "locker",
	"Y": "cabinet",
	"X": "chest",
	"Z": "glass_locker",
	"T": "terminal",
	"M": "machine",
}
const VENDING_CHARS := { "H": "stim", "G": "grenade" }

var grid: RoomGrid
var player_start := Vector2.ZERO
var spawn_points: Array[Vector2] = []
var pods: Array[Vector2] = []
## Per pod, the way out from the wall it is set into (ZERO with no wall
## beside it).
var pod_facings: Array[Vector2] = []
var pack_starts: Array[Vector2] = []
var pack_waypoints: Array[Vector2] = []
## One entry per bulkhead: its cells.
var bulkheads: Array[Array] = []
## One entry per bit door: its cells.
var bit_doors: Array[Array] = []
var vent_cells: Array[Vector2i] = []
## Placed enemies: world position and enemy id, in reading order.
var enemy_positions: Array[Vector2] = []
var enemy_ids: Array[String] = []
## Container id per cell, in reading order (see Containers).
var container_cells: Dictionary[Vector2i, String] = { }
## Vending machine id per cell, in reading order (see Vending).
var vending_cells: Dictionary[Vector2i, String] = { }


static func parse(rows: PackedStringArray) -> LevelLayout:
	var layout := LevelLayout.new()
	layout.grid = RoomGrid.from_rows(rows)
	var doors: Dictionary = { }
	var bits: Dictionary = { }
	for y: int in rows.size():
		for x: int in rows[y].length():
			layout._read_cell(rows[y][x], Vector2i(x, y), doors)
			if rows[y][x] == "B":
				bits[Vector2i(x, y)] = true
	layout.bulkheads = LevelLayout._group(doors)
	layout.bit_doors = LevelLayout._group(bits)
	return layout


func _read_cell(ch: String, cell: Vector2i, doors: Dictionary) -> void:
	var at: Vector2 = RoomGrid.cell_center(cell)
	match ch:
		"P":
			player_start = at
		"S":
			spawn_points.append(at)
		"O":
			pods.append(at)
			pod_facings.append(_out_from_wall(cell))
		"D":
			doors[cell] = true
		"v":
			vent_cells.append(cell)
		"K":
			pack_starts.append(at)
		"k":
			pack_waypoints.append(at)
		_:
			if CONTAINER_CHARS.has(ch):
				container_cells[cell] = CONTAINER_CHARS[ch]
			elif VENDING_CHARS.has(ch):
				vending_cells[cell] = VENDING_CHARS[ch]
			elif ENEMY_CHARS.has(ch):
				enemy_positions.append(at)
				enemy_ids.append(ENEMY_CHARS[ch])


## Away from the wall beside `cell` (the first of N, E, S, W), or ZERO.
func _out_from_wall(cell: Vector2i) -> Vector2:
	for dir: String in SlotGraph.DIRS:
		if grid.is_solid(cell + SlotGraph.DIRS[dir]):
			return Vector2(-SlotGraph.DIRS[dir])
	return Vector2.ZERO


## Flood-fills adjacent cells (keys of doors) into groups, in reading order.
static func _group(doors: Dictionary) -> Array[Array]:
	var groups: Array[Array] = []
	var seen: Dictionary = { }
	for start: Vector2i in doors:
		if seen.has(start):
			continue
		var cells: Array[Vector2i] = []
		var stack: Array[Vector2i] = [start]
		seen[start] = true
		while not stack.is_empty():
			var cell: Vector2i = stack.pop_back()
			cells.append(cell)
			for step: Vector2i in FlowField.ORTHOGONALS:
				var next: Vector2i = cell + step
				if doors.has(next) and not seen.has(next):
					seen[next] = true
					stack.append(next)
		groups.append(cells)
	return groups


## The waypoint nearest `start` (the pack's patrol turn point), or `start`.
func waypoint_for(start: Vector2) -> Vector2:
	var best: Vector2 = start
	var best_dist: float = INF
	for point: Vector2 in pack_waypoints:
		if point.distance_to(start) < best_dist:
			best = point
			best_dist = point.distance_to(start)
	return best


## Container ids used by the layout, each once.
func used_container_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in container_cells.values():
		if not ids.has(id):
			ids.append(id)
	return ids


## Vending machine ids used by the layout, each once.
func used_vending_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in vending_cells.values():
		if not ids.has(id):
			ids.append(id)
	return ids


## Enemy ids used by the placements, each once.
func used_enemy_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in enemy_ids:
		if not ids.has(id):
			ids.append(id)
	return ids
