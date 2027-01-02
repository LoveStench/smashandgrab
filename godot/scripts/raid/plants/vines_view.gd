class_name VinesView
extends Node2D
## The First seed's vines over every doorway (Draft 110, art bible art_vines),
## over the creatures that slip between them. Three looks across the sheet;
## whole, cut once and cut twice down it. They come up out of the floor.

const SHEET := preload("res://assets/art/raid/vines.png")
const CELL := Vector2(32, 56)
## Each row has this much empty space under it.
const ROW := 64.0
## From the top of a cell to the middle of its tile.
const FOOT := 40.0
const LOOKS := 3
const ROWS := 3
const GROW_SECONDS := 0.7
const MARGIN := 64.0

var vines: RaidVines
var player: RaidPlayer

var _grown: float = 0.0


func _process(delta: float) -> void:
	if vines != null and vines.closed:
		_grown = minf(_grown + delta / GROW_SECONDS, 1.0)
		queue_redraw()


func _draw() -> void:
	if vines == null or not vines.closed:
		return
	var seen: Rect2 = MachineFloorView.view_of(player).grow(MARGIN)
	var standing: Dictionary[Vector2i, int] = vines.standing()
	var cells: Array[Vector2i] = []
	cells.assign(standing.keys())
	cells.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return a.y < b.y,
	)
	for cell: Vector2i in cells:
		var at: Vector2 = RoomGrid.cell_center(cell)
		if seen.has_point(at):
			_draw_vine(at, posmod(hash(cell), LOOKS), row_for(standing[cell], vines.cuts))


## The row that shows `done` cuts out of `most`: the last is nearly through.
static func row_for(done: int, most: int) -> int:
	return clampi(floori(float(done) * ROWS / maxi(most, 1)), 0, ROWS - 1)


func _draw_vine(at: Vector2, look: int, row: int) -> void:
	var tall: float = roundf(CELL.y * _grown)
	var rect := Rect2(at.x - CELL.x * 0.5, at.y - FOOT + CELL.y - tall, CELL.x, tall)
	draw_texture_rect_region(SHEET, rect, Rect2(look * CELL.x, row * ROW, CELL.x, tall))
