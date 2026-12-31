class_name WaveRoutes
extends RefCounted
## Finds the ways into the fight (DESIGN §5, Draft 66). It looks at places just
## off screen, follows the shared flow field from each towards the player, and
## groups them by the side their path arrives from. Two doors that lead into
## the same corridor are one way; a dead end has one, a corridor two, an open
## hall six or so. Run twice a wave, never per frame.

## Rings of places looked at, this many cells beyond the screen.
const RINGS: Array[int] = [2, 4, 7, 11]
## Along a ring, every so many cells.
const RING_STEP := 2
## Paths that arrive within this angle of each other are the same way.
const SAME_WAY := 0.6
const FAR := 2147483647


## `screen` is in cells. Nothing within `pod_radius` of `pods` is used, nor
## anything with further to walk than `longest_walk` pixels.
static func find(
	grid: RoomGrid,
	field: FlowField,
	screen: Rect2i,
	pods: Array[Vector2],
	pod_radius: float,
	approach_cells: int,
	longest_walk: float,
) -> Array[WaveWay]:
	var ways: Array[WaveWay] = []
	var known: Dictionary[Vector2i, Vector2i] = { }
	var far: PackedInt32Array = field.distances()
	for margin: int in RINGS:
		for cell: Vector2i in _ring(screen.grow(margin)):
			if not field.box.has_point(cell) or grid.blocks(cell, true):
				continue
			var steps: int = field.distance(cell)
			if steps == FlowField.UNREACHABLE or steps * RoomGrid.TILE > longest_walk:
				continue
			var at: Vector2 = RoomGrid.cell_center(cell)
			if _near_any(at, pods, pod_radius):
				continue
			var turn: Vector2i = _approach(
				field.target_cell,
				far,
				grid.width,
				cell,
				approach_cells,
				known,
			)
			var angle: float = Vector2(turn - field.target_cell).angle()
			_way_at(ways, angle).add(at, steps * RoomGrid.TILE)
	return ways


## The cells round the edge of `box`, every RING_STEP.
static func _ring(box: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(box.position.x, box.end.x, RING_STEP):
		cells.append(Vector2i(x, box.position.y))
		cells.append(Vector2i(x, box.end.y - 1))
	for y: int in range(box.position.y + 1, box.end.y - 1, RING_STEP):
		cells.append(Vector2i(box.position.x, y))
		cells.append(Vector2i(box.end.x - 1, y))
	return cells


static func _near_any(at: Vector2, points: Array[Vector2], radius: float) -> bool:
	for point: Vector2 in points:
		if at.distance_squared_to(point) < radius * radius:
			return true
	return false


## Where the path from `cell` is `steps` cells from the player. Paths soon
## join, so `known` remembers every cell already followed. `far` is every cell's
## distance, read straight: a call for each neighbour costs more than the work.
static func _approach(
	target: Vector2i,
	far: PackedInt32Array,
	width: int,
	cell: Vector2i,
	steps: int,
	known: Dictionary[Vector2i, Vector2i],
) -> Vector2i:
	var walked: Array[Vector2i] = []
	var at: Vector2i = cell
	while far[at.y * width + at.x] > steps and not known.has(at):
		walked.append(at)
		var next: Vector2i = _downhill(target, far, width, at)
		if next == at:
			break
		at = next
	var found: Vector2i = known.get(at, at)
	for each: Vector2i in walked:
		known[each] = found
	return found


## The neighbour one step nearer the player. Of two as good, the one along the
## longer side, so a path over open floor closes in the way a creature does.
static func _downhill(
	target: Vector2i,
	far: PackedInt32Array,
	width: int,
	cell: Vector2i,
) -> Vector2i:
	var left: Vector2i = (target - cell).abs()
	var best: Vector2i = cell
	var index: int = cell.y * width + cell.x
	var best_distance: int = far[index]
	for step: Vector2i in FlowField.ORTHOGONALS:
		var x: int = cell.x + step.x
		var next: int = index + step.y * width + step.x
		if x < 0 or x >= width or next < 0 or next >= far.size():
			continue
		var distance: int = far[next]
		if distance > best_distance or distance == FAR:
			continue
		var along: bool = (step.x != 0) == (left.x >= left.y)
		if distance < best_distance or (along and best != cell):
			best = cell + step
			best_distance = distance
	return best


## The way that arrives from about `angle`, made if there is none yet.
static func _way_at(ways: Array[WaveWay], angle: float) -> WaveWay:
	for way: WaveWay in ways:
		if absf(angle_difference(way.angle, angle)) < SAME_WAY:
			return way
	var made := WaveWay.new()
	made.angle = angle
	ways.append(made)
	return made


## The ways a shape takes, picked so that at least one is left open wherever
## there is more than one. Empty if the shape does not fit here.
static func pick(
	shape: WaveShape,
	ways: Array[WaveWay],
	rng: RandomNumberGenerator,
) -> Array[WaveWay]:
	var none: Array[WaveWay] = []
	if ways.size() < shape.needs_ways or ways.is_empty():
		return none
	var first: WaveWay = ways[rng.randi_range(0, ways.size() - 1)]
	match shape.uses:
		"opposite":
			return [first, _furthest_from(first, ways)]
		"all_but_one":
			return _all_but(first, ways)
	return [first]


static func _furthest_from(from: WaveWay, ways: Array[WaveWay]) -> WaveWay:
	var best: WaveWay = null
	var best_turn: float = -1.0
	for way: WaveWay in ways:
		var turn: float = absf(angle_difference(from.angle, way.angle))
		if way != from and turn > best_turn:
			best = way
			best_turn = turn
	return best


## Everything but the way out; in the open, but its nearest neighbour too, or
## the gap would close before it could be used.
static func _all_but(out: WaveWay, ways: Array[WaveWay]) -> Array[WaveWay]:
	var beside: WaveWay = null
	if ways.size() > 5:
		for way: WaveWay in ways:
			if way == out:
				continue
			var turn: float = absf(angle_difference(out.angle, way.angle))
			if beside == null or turn < absf(angle_difference(out.angle, beside.angle)):
				beside = way
	var used: Array[WaveWay] = []
	for way: WaveWay in ways:
		if way != out and way != beside:
			used.append(way)
	return used
