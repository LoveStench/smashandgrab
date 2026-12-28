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
	var foot: Dictionary[Vector2i, bool] = reach(level, starts[0], FOOT_BLOCKS)
	for pod: Vector2i in _cells_of(level, "O"):
		if not foot.has(pod):
			found.append("pod at %s is not reachable on foot" % pod)
	if _cells_of(level, "O").is_empty():
		found.append("has no pod")
	for cell: Vector2i in level.quest_items:
		if not foot.has(cell):
			found.append("quest item at %s is not reachable on foot" % cell)
	if not level.hulk_prize().is_empty() and not foot.has(level.prize_cell):
		found.append("has no room for its prize")
	var all: Dictionary[Vector2i, bool] = reach(level, starts[0], SEALED)
	for y: int in level.height:
		for x: int in level.width:
			var cell := Vector2i(x, y)
			if not SEALED.contains(level.char_at(cell)) and not all.has(cell):
				found.append("tile %s is sealed off" % cell)
				return found
	return found


## Tiles reachable from `start` through tiles not in `blocks` (4-way).
static func reach(
	level: GeneratedLevel,
	start: Vector2i,
	blocks: String,
) -> Dictionary[Vector2i, bool]:
	var seen: Dictionary[Vector2i, bool] = { start: true }
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var cell: Vector2i = stack.pop_back()
		for step: Vector2i in FlowField.ORTHOGONALS:
			var next: Vector2i = cell + step
			if seen.has(next) or not level.in_bounds(next) or blocks.contains(level.char_at(next)):
				continue
			seen[next] = true
			stack.append(next)
	return seen


static func _cells_of(level: GeneratedLevel, mark: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var code: int = mark.unicode_at(0)
	for i: int in level.cells.size():
		if level.cells[i] == code:
			cells.append(Vector2i(i % level.width, floori(float(i) / level.width)))
	return cells
