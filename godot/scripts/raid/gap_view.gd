class_name GapView
extends Node2D
## Tears in the deck (art bible art_raid_gap), drawn once over the plain gap
## tiles and the blood: black with stars far below, the cut edge of the deck
## showing on the far side and a pale lip all round, so a gap reads as a
## hole you cannot walk over and never as dark floor (Draft 81). Where the gap is
## water (Draft 110) only the lip is drawn, over WaterView.

const VOID := Color("040507")
const LIP := Color("98a2ae")
const LIP_DARK := Color("4a515c")
const CUT := Color("343a44")
const CUT_DARK := Color("1b1f26")
const STARS: Array[Color] = [Color("5a6476"), Color("8f9bb0"), Color("38404e")]
const TILE := RoomGrid.TILE
## The lip's width, and how much of the cut deck shows on the far side.
const LIP_WIDTH := 3.0
const CUT_DEPTH := 9.0
const STARS_PER_TILE := 2

var _grid: RoomGrid
var _is_water: Callable


func setup(grid: RoomGrid, is_water: Callable = Callable()) -> void:
	_grid = grid
	_is_water = is_water
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	for y: int in _grid.height:
		for x: int in _grid.width:
			if _grid.is_gap(Vector2i(x, y)):
				_draw_gap(Vector2i(x, y))


func _draw_gap(cell: Vector2i) -> void:
	var at: Vector2 = Vector2(cell) * TILE
	var water: bool = _is_water.is_valid() and _is_water.call(cell)
	if not water:
		_draw_void(at, cell)
	var sides: PackedByteArray = open_sides(_grid, cell)
	if sides[0] == 1:
		_draw_far_edge(at)
	if sides[1] == 1:
		draw_rect(Rect2(at, Vector2(LIP_WIDTH, TILE)), LIP_DARK)
		draw_rect(Rect2(at, Vector2(1, TILE)), LIP)
	if sides[2] == 1:
		draw_rect(Rect2(at + Vector2(TILE - LIP_WIDTH, 0), Vector2(LIP_WIDTH, TILE)), LIP_DARK)
		draw_rect(Rect2(at + Vector2(TILE - 1, 0), Vector2(1, TILE)), LIP)
	if sides[3] == 1:
		draw_rect(Rect2(at + Vector2(0, TILE - LIP_WIDTH), Vector2(TILE, LIP_WIDTH)), LIP)


func _draw_void(at: Vector2, cell: Vector2i) -> void:
	draw_rect(Rect2(at, Vector2.ONE * TILE), VOID)
	for k: int in STARS_PER_TILE:
		var spot := Vector2(HulkTiles.noise(cell, k, 7), HulkTiles.noise(cell, k, 8))
		draw_rect(Rect2((at + spot * TILE).floor(), Vector2.ONE), STARS[k % STARS.size()])


## The deck's cut edge under the lip, with the ends of its ribs.
func _draw_far_edge(at: Vector2) -> void:
	draw_rect(Rect2(at, Vector2(TILE, LIP_WIDTH)), LIP)
	draw_rect(Rect2(at + Vector2(0, LIP_WIDTH), Vector2(TILE, CUT_DEPTH)), CUT)
	draw_rect(Rect2(at + Vector2(0, LIP_WIDTH + CUT_DEPTH - 2), Vector2(TILE, 2)), CUT_DARK)
	for rib: int in 4:
		var x: float = 3.0 + rib * TILE / 4.0
		draw_rect(Rect2(at + Vector2(x, LIP_WIDTH), Vector2(2, CUT_DEPTH - 2)), CUT_DARK)


## 1 where the gap at `cell` ends: above, left, right, below.
static func open_sides(grid: RoomGrid, cell: Vector2i) -> PackedByteArray:
	var sides := PackedByteArray()
	for step: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		sides.append(0 if grid.is_gap(cell + step) else 1)
	return sides
