class_name GridMover
extends RefCounted
## Moves a circle through a RoomGrid, sliding along walls (and, for walkers,
## along gaps; flyers pass over gaps). Each axis is
## resolved on its own so diagonal movement slides. Motion per call must be
## under one tile (32px), which holds for every speed at 60 ticks.

const SKIN := 0.01


## Largest radius + step the clear-cell fast path is safe for (half a tile).
const FAST_PATH_LIMIT := 16.0


static func move(
	grid: RoomGrid,
	from: Vector2,
	motion: Vector2,
	radius: float,
	ground: bool = true,
) -> Vector2:
	if radius + maxf(absf(motion.x), absf(motion.y)) < FAST_PATH_LIMIT:
		if grid.is_clear(RoomGrid.world_to_cell(from), ground):
			return from + motion
	var pos: Vector2 = from
	if motion.x != 0.0:
		pos.x = _resolve_axis(grid, pos, motion.x, radius, 0, ground)
	if motion.y != 0.0:
		pos.y = _resolve_axis(grid, pos, motion.y, radius, 1, ground)
	return pos


static func _resolve_axis(
	grid: RoomGrid,
	pos: Vector2,
	amount: float,
	radius: float,
	axis: int,
	ground: bool,
) -> float:
	var target: float = pos[axis] + amount
	var leading: float = target + signf(amount) * radius
	var lead_cell: int = floori(leading / RoomGrid.TILE)
	var other: int = 1 - axis
	var first: int = floori((pos[other] - radius + SKIN) / RoomGrid.TILE)
	var last: int = floori((pos[other] + radius - SKIN) / RoomGrid.TILE)
	for i: int in range(first, last + 1):
		var cell := Vector2i(lead_cell, i) if axis == 0 else Vector2i(i, lead_cell)
		if grid.blocks(cell, ground):
			if amount > 0.0:
				return minf(target, lead_cell * RoomGrid.TILE - radius - SKIN)
			return maxf(target, (lead_cell + 1) * RoomGrid.TILE + radius + SKIN)
	return target
