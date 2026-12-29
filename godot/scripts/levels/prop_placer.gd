class_name PropPlacer
extends RefCounted
## Where a biome prop (Draft 47) may stand on a generated level. A prop is a
## container that stays solid once broken, so it must never pinch a passage
## (Draft 28: passages two tiles wide): its footprint is floor or container
## spots, and MARGIN tiles round it are clear of anything that blocks, except
## that it may stand with its back to a straight wall that runs MARGIN tiles
## past each side.

const MARGIN := 2
const NOWHERE := Vector2i(-1, -1)
## Level chars that block, besides containers (LevelLayout.CONTAINER_CHARS).
const BLOCKERS := "#~vDBOPHGA"
const FOOTPRINT_OK := ".c"


static func blocks(ch: String) -> bool:
	return BLOCKERS.contains(ch) or LevelLayout.CONTAINER_CHARS.has(ch)


## Where a prop of `size` goes for a container spot at `cell`: back against
## the wall when the spot is a step out from one (most are, and out there it
## would pinch the way behind it), else on the spot; NOWHERE if neither fits.
static func spot_near(level: GeneratedLevel, cell: Vector2i, size: Vector2i) -> Vector2i:
	for at: Vector2i in [cell + Vector2i.UP, cell]:
		var free: bool = at == cell or backed(level, at, size)
		if free and fits(level, at, size):
			return at
	return NOWHERE


## True if a prop of `size` fits with its top-left at `cell`.
static func fits(level: GeneratedLevel, cell: Vector2i, size: Vector2i) -> bool:
	for y: int in size.y:
		for x: int in size.x:
			var part: Vector2i = cell + Vector2i(x, y)
			if not level.in_bounds(part) or not FOOTPRINT_OK.contains(level.char_at(part)):
				return false
	var top: int = 0 if backed(level, cell, size) else -MARGIN
	for y: int in range(top, size.y + MARGIN):
		for x: int in range(-MARGIN, size.x + MARGIN):
			if x >= 0 and y >= 0 and x < size.x and y < size.y:
				continue
			var near: Vector2i = cell + Vector2i(x, y)
			if not level.in_bounds(near) or blocks(level.char_at(near)):
				return false
	return true


## True if a straight wall runs along the prop's top, MARGIN past each side.
static func backed(level: GeneratedLevel, cell: Vector2i, size: Vector2i) -> bool:
	for x: int in range(-MARGIN, size.x + MARGIN):
		var above: Vector2i = cell + Vector2i(x, -1)
		if not level.in_bounds(above) or level.char_at(above) != "#":
			return false
	return true


## Writes the prop's char on every cell of its footprint.
static func place(level: GeneratedLevel, cell: Vector2i, size: Vector2i, mark: String) -> void:
	for y: int in size.y:
		for x: int in size.x:
			level.set_char(cell + Vector2i(x, y), mark)
