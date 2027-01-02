class_name VentView
extends Node2D
## Vent grates (art bible fx_vent), drawn over the swarm: bars across a dark
## duct, so a vent reads as "the swarm comes through here, you cannot". A row
## a biome; vents do not change.

const SHEET := preload("res://assets/art/raid/vents.png")
const ROWS: Array[String] = ["industrial", "science", "flesh", "biodome"]
const TILE := RoomGrid.TILE

var _cells: Array[Vector2i] = []
var _grid: RoomGrid
var _biome_at: Callable


func setup(grid: RoomGrid, cells: Array[Vector2i], biome_at: Callable = Callable()) -> void:
	_grid = grid
	_cells = cells
	_biome_at = biome_at
	queue_redraw()


func _draw() -> void:
	for cell: Vector2i in _cells:
		var biome: String = _biome_at.call(cell) if _biome_at.is_valid() else ROWS[0]
		var from := Rect2(0, maxi(ROWS.find(biome), 0) * TILE, TILE, TILE)
		# The bars lie across the way through.
		var turn: float = PI / 2.0 if _runs_across(cell) else 0.0
		draw_set_transform(RoomGrid.cell_center(cell), turn)
		draw_texture_rect_region(SHEET, Rect2(-Vector2.ONE * TILE * 0.5, Vector2.ONE * TILE), from)
	draw_set_transform(Vector2.ZERO)


## True if the duct at `cell` runs left to right (walls above or below it).
func _runs_across(cell: Vector2i) -> bool:
	var up: Vector2i = cell + Vector2i.UP
	var down: Vector2i = cell + Vector2i.DOWN
	return _grid.is_solid(up) or _grid.is_solid(down)
