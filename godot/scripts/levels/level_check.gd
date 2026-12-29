class_name LevelCheck
extends RefCounted
## Solvability of a generated level (CLAUDE.md procgen rules): one dock
## start; every pod and quest item reachable on foot from it with bit doors
## shut and every container and machine intact; and no floor sealed off
## (with bit doors open and containers broken, every non-wall tile is
## reachable by the swarm, vents included). Empty means solvable.

## Tiles the player cannot cross on the way to a pod (bulkheads start open).
const FOOT_BLOCKS := "#~vBCLHG"
## Tiles nothing crosses once containers break and bit doors open.
const SEALED := "#~"


static func problems(level: GeneratedLevel) -> PackedStringArray:
	var found := PackedStringArray()
	var starts: Array[Vector2i] = _cells_of(level, "P")
	if starts.size() != 1:
		found.append("needs one dock start 'P' (has %d)" % starts.size())
		return found
	var foot: PackedByteArray = reach(level, starts[0], FOOT_BLOCKS)
	for pod: Vector2i in _cells_of(level, "O"):
		if not _reached(level, foot, pod):
			found.append("pod at %s is not reachable on foot" % pod)
	if _cells_of(level, "O").is_empty():
		found.append("has no pod")
	for cell: Vector2i in level.quest_items:
		if not _reached(level, foot, cell):
			found.append("quest item at %s is not reachable on foot" % cell)
	if not level.hulk_prize().is_empty() and not _reached(level, foot, level.prize_cell):
		found.append("has no room for its prize")
	var sealed: int = _first_sealed(level, reach(level, starts[0], SEALED))
	if sealed >= 0:
		found.append("tile %s is sealed off" % _cell_of(level, sealed))
	return found


## The first tile that should be open to the swarm and is not in `all`, or -1.
static func _first_sealed(level: GeneratedLevel, all: PackedByteArray) -> int:
	var shut: PackedByteArray = level.marks_table(SEALED)
	for i: int in level.cells.size():
		if all[i] == 0 and shut[level.cells[i]] == 0:
			return i
	return -1


## The tiles reachable from `start` through tiles not in `blocks` (4-way): 1 for
## each, row by row like the level's cells.
static func reach(level: GeneratedLevel, start: Vector2i, blocks: String) -> PackedByteArray:
	var shut: PackedByteArray = level.marks_table(blocks)
	var tiles: PackedByteArray = level.cells
	var wide: int = level.width
	var last: int = tiles.size() - wide
	var seen := PackedByteArray()
	seen.resize(tiles.size())
	var stack := PackedInt32Array([start.y * wide + start.x])
	seen[stack[0]] = 1
	while not stack.is_empty():
		var at: int = stack[-1]
		stack.resize(stack.size() - 1)
		var x: int = at % wide
		if x > 0 and seen[at - 1] == 0 and shut[tiles[at - 1]] == 0:
			seen[at - 1] = 1
			stack.append(at - 1)
		if x < wide - 1 and seen[at + 1] == 0 and shut[tiles[at + 1]] == 0:
			seen[at + 1] = 1
			stack.append(at + 1)
		if at >= wide and seen[at - wide] == 0 and shut[tiles[at - wide]] == 0:
			seen[at - wide] = 1
			stack.append(at - wide)
		if at < last and seen[at + wide] == 0 and shut[tiles[at + wide]] == 0:
			seen[at + wide] = 1
			stack.append(at + wide)
	return seen


static func _reached(level: GeneratedLevel, tiles: PackedByteArray, cell: Vector2i) -> bool:
	return level.in_bounds(cell) and tiles[cell.y * level.width + cell.x] == 1


static func _cell_of(level: GeneratedLevel, i: int) -> Vector2i:
	return Vector2i(i % level.width, floori(float(i) / level.width))


static func _cells_of(level: GeneratedLevel, mark: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var code: int = mark.unicode_at(0)
	for i: int in level.cells.size():
		if level.cells[i] == code:
			cells.append(_cell_of(level, i))
	return cells
