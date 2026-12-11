class_name VentView
extends Node2D
## Code-drawn vent grates (in-house, see art bible fx_vent): a dark duct with
## grey slats across it, so a vent reads as "the swarm comes through here,
## you cannot". Drawn once; vents do not change in Stage 4.

const DUCT := Color("15171c")
const SLAT := Color("9aa0aa")
const RIM := Color("5a606e")

var _cells: Array[Vector2i] = []
var _grid: RoomGrid


func setup(grid: RoomGrid, cells: Array[Vector2i]) -> void:
	_grid = grid
	_cells = cells
	queue_redraw()


func _draw() -> void:
	for cell: Vector2i in _cells:
		var rect := Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE)
		draw_rect(rect, RIM)
		draw_rect(rect.grow(-3), DUCT)
		var across: bool = (
			_grid.is_vent(cell + Vector2i.LEFT) or _grid.is_vent(cell + Vector2i.RIGHT)
		)
		for k: int in 4:
			var t: float = 6.0 + k * 6.5
			if across:
				draw_line(rect.position + Vector2(t, 4), rect.position + Vector2(t, 28), SLAT, 2.0)
			else:
				draw_line(rect.position + Vector2(4, t), rect.position + Vector2(28, t), SLAT, 2.0)
