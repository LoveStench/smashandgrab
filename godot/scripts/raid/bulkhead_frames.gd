class_name BulkheadFrames
extends RefCounted
## Which picture each bulkhead cell shows (Draft 49, in-house front-facing
## doors, art bible art_bulkheads). The sheet has a CELL a tile, drawn ABOVE
## the tile's top (the door stands up out of it):
##   columns: frame  0 open, 1-2 between, 3 shut, 4 shut and battered, 5 broken
##   rows:    piece  0-3 a door across a horizontal wall (first, middle, last,
##                   single cell): a shutter rolling down from its housing;
##                   4-7 a door in a vertical wall (top, middle, bottom,
##                   single): a blade rising out of a floor slot.
## Opening and shutting play the in-between frames over `seconds`; the state
## itself changes at once (Bulkheads), so the picture never lies for long.

const TILE := 32
const SHEET := "res://assets/art/doors/bulkheads.png"
const CELL := Vector2(32, 64)
const ABOVE := 28.0
const FRAMES := 6
const PIECES := 8
const OPEN := 0
const SHUT := 3
const BATTERED := 4
const BROKEN := 5
const FIRST := 0
const MIDDLE := 1
const LAST := 2
const SINGLE := 3
const VERTICAL_ROW := 4
## A shut door at or below this share of its HP shows the battered frame.
const BATTERED_BELOW := 0.5


## The piece a cell plays: index of the cell along the door of `count` cells.
static func piece(index: int, count: int) -> int:
	if count <= 1:
		return SINGLE
	if index <= 0:
		return FIRST
	if index >= count - 1:
		return LAST
	return MIDDLE


## True if the door's cells run left to right (it sits in a horizontal
## wall). A single cell counts as horizontal.
static func is_horizontal(cells: Array) -> bool:
	return cells.size() < 2 or (cells[0] as Vector2i).y == (cells[1] as Vector2i).y


## The cells sorted along the door (left to right, or top to bottom).
static func sorted(cells: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell: Vector2i in cells:
		out.append(cell)
	out.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return a.x + a.y < b.x + b.y,
	)
	return out


## The frame for a door in `state` (Bulkheads.State) `since` seconds after it
## last changed, with `hp_share` (0 to 1) of its HP left. `seconds` <= 0
## skips the animation.
static func frame(state: int, since: float, hp_share: float, seconds: float) -> int:
	if state == Bulkheads.State.BROKEN:
		return BROKEN
	var done: float = 1.0 if seconds <= 0.0 else clampf(since / seconds, 0.0, 1.0)
	var step: int = roundi(done * SHUT)
	if state == Bulkheads.State.OPEN:
		return SHUT - step
	if step == SHUT and hp_share <= BATTERED_BELOW:
		return BATTERED
	return step


## Atlas coords in the sheet for a piece and frame.
static func coords(horizontal: bool, piece_index: int, frame_index: int) -> Vector2i:
	return Vector2i(frame_index, piece_index + (0 if horizontal else VERTICAL_ROW))
