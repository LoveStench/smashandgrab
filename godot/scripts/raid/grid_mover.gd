class_name GridMover
extends RefCounted
## Moves a circle through a RoomGrid, sliding along walls (and, for walkers,
## along gaps; flyers pass over gaps). Each axis is
## resolved on its own so diagonal movement slides. Motion per call must be
## under one tile (32px), which holds for every speed at 60 ticks.

const SKIN := 0.01


## Largest radius + step the clear-cell fast path is safe for (half a tile).
const FAST_PATH_LIMIT := 16.0


## Steps longer than this are split: the axis check only looks at the cell
## the step ends in, so a longer step (big knocks add up) could jump a gap's
## edge or a wall (playtest bug 2026-12-11: enemies standing in gaps).
const MAX_STEP := 16.0
## The player slips round a corner they overlap by no more than this.
const CORNER := 9.0


static func move(
	grid: RoomGrid,
	from: Vector2,
	motion: Vector2,
	radius: float,
	ground: bool = true,
) -> Vector2:
	var longest: float = maxf(absf(motion.x), absf(motion.y))
	if longest > MAX_STEP:
		var parts: int = ceili(longest / MAX_STEP)
		var pos: Vector2 = from
		for k: int in parts:
			pos = _move_step(grid, pos, motion / parts, radius, ground)
		return pos
	return _move_step(grid, from, motion, radius, ground)


static func _move_step(
	grid: RoomGrid,
	from: Vector2,
	motion: Vector2,
	radius: float,
	ground: bool,
) -> Vector2:
	if radius + maxf(absf(motion.x), absf(motion.y)) < FAST_PATH_LIMIT:
		if grid.is_clear(RoomGrid.world_to_cell(from), ground):
			return from + motion
	var pos: Vector2 = from
	var mask: PackedByteArray = grid.block_mask(ground)
	if motion.x != 0.0:
		pos.x = _resolve_axis(grid, mask, pos, motion.x, radius, 0)
	if motion.y != 0.0:
		pos.y = _resolve_axis(grid, mask, pos, motion.y, radius, 1)
	return pos


## Moves the player: like a walker, but vents block too. Off the vents'
## neighbourhood (and on levels without vents) it is the walker move.
static func move_player(grid: RoomGrid, from: Vector2, motion: Vector2, radius: float) -> Vector2:
	var longest: float = maxf(absf(motion.x), absf(motion.y))
	if longest > MAX_STEP:
		var parts: int = ceili(longest / MAX_STEP)
		var pos: Vector2 = from
		for k: int in parts:
			pos = _player_step(grid, pos, motion / parts, radius)
		return pos
	return _player_step(grid, from, motion, radius)


static func _player_step(grid: RoomGrid, from: Vector2, motion: Vector2, radius: float) -> Vector2:
	if not grid.has_vents():
		return _move_step(grid, from, motion, radius, true)
	if radius + maxf(absf(motion.x), absf(motion.y)) < FAST_PATH_LIMIT:
		var cell: Vector2i = RoomGrid.world_to_cell(from)
		if grid.is_clear(cell, true) and not grid.vent_near(cell):
			return from + motion
	var pos: Vector2 = from
	var mask: PackedByteArray = grid.player_mask()
	if motion.x != 0.0:
		pos.x = _resolve_axis(grid, mask, pos, motion.x, radius, 0)
	if motion.y != 0.0:
		pos.y = _resolve_axis(grid, mask, pos, motion.y, radius, 1)
	return pos


## Slides along one axis, reading the grid's block mask directly (cells
## outside the grid block).
static func _resolve_axis(
	grid: RoomGrid,
	mask: PackedByteArray,
	pos: Vector2,
	amount: float,
	radius: float,
	axis: int,
) -> float:
	var target: float = pos[axis] + amount
	var leading: float = target + signf(amount) * radius
	var lead_cell: int = floori(leading / RoomGrid.TILE)
	var other: int = 1 - axis
	var first: int = floori((pos[other] - radius + SKIN) / RoomGrid.TILE)
	var last: int = floori((pos[other] + radius - SKIN) / RoomGrid.TILE)
	var w: int = grid.width
	var h: int = grid.height
	for i: int in range(first, last + 1):
		var x: int = lead_cell if axis == 0 else i
		var y: int = i if axis == 0 else lead_cell
		if x < 0 or y < 0 or x >= w or y >= h or mask[y * w + x] != 0:
			if amount > 0.0:
				return minf(target, lead_cell * RoomGrid.TILE - radius - SKIN)
			return maxf(target, (lead_cell + 1) * RoomGrid.TILE + radius + SKIN)
	return target


## The player pushed straight at something and `stopped` short. If only a
## corner is in the way (the rest of the side ahead is open), steps sideways
## to clear it, no faster than they push; otherwise stays put.
static func round_corner(grid: RoomGrid, stopped: Vector2, push: Vector2, radius: float) -> Vector2:
	var axis: int = 0 if absf(push.x) >= absf(push.y) else 1
	var other: int = 1 - axis
	if absf(push[axis]) < SKIN or absf(push[other]) > absf(push[axis]) * 0.3:
		return stopped
	var ahead: int = floori((stopped[axis] + signf(push[axis]) * (radius + 1.0)) / RoomGrid.TILE)
	var low: float = stopped[other] - radius
	var high: float = stopped[other] + radius
	var first: int = floori((low + SKIN) / RoomGrid.TILE)
	var last: int = floori((high - SKIN) / RoomGrid.TILE)
	var first_shut: bool = _shut(grid, ahead, first, axis)
	if first == last or first_shut == _shut(grid, ahead, last, axis):
		return stopped
	var edge: float = last * RoomGrid.TILE
	var needed: float = edge - low + SKIN if first_shut else edge - high - SKIN
	if absf(needed) > CORNER:
		return stopped
	var step := Vector2.ZERO
	step[other] = signf(needed) * minf(absf(needed), absf(push[axis]))
	return move_player(grid, stopped, step, radius)


## The way (one axis, length 1) a move from `from` by `motion` was stopped,
## or ZERO if it got through or slid on along the wall it was mostly heading.
static func stopped_way(from: Vector2, to: Vector2, motion: Vector2) -> Vector2:
	var axis: int = 0 if absf(motion.x) >= absf(motion.y) else 1
	if absf(motion[axis]) < SKIN or absf(to[axis] - from[axis]) > absf(motion[axis]) * 0.25:
		return Vector2.ZERO
	var way := Vector2.ZERO
	way[axis] = signf(motion[axis])
	return way


static func _shut(grid: RoomGrid, ahead: int, along: int, axis: int) -> bool:
	return grid.stops_player(Vector2i(ahead, along) if axis == 0 else Vector2i(along, ahead))
