class_name WaterView
extends Node2D
## The Biodome's water (Draft 110, art bible fx_water, art_lilies): its gaps are
## pools, not tears, with lilies on some. GapView draws the edge round them.

const SHADER := preload("res://resources/shaders/water.gdshader")
const LILIES := preload("res://assets/art/raid/lilies.png")
const TILE := RoomGrid.TILE
const LILY_SHARE := 0.22
const BOBS_PER_SECOND := 0.8

var cells: Array[Vector2i] = []

var _lilies := Node2D.new()
var _material := ShaderMaterial.new()
var _clock: float = 0.0
var _bob: int = 0


## Water fills every gap of `grid` that `is_water` says does.
func setup(grid: RoomGrid, is_water: Callable) -> void:
	for y: int in grid.height:
		for x: int in grid.width:
			var cell := Vector2i(x, y)
			if grid.is_gap(cell) and is_water.call(cell):
				cells.append(cell)
	_material.shader = SHADER
	material = _material
	_lilies.draw.connect(_draw_lilies)
	add_child(_lilies)
	set_process(not cells.is_empty())


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("clock", _clock)
	if int(_clock * BOBS_PER_SECOND) != _bob:
		_bob = int(_clock * BOBS_PER_SECOND)
		_lilies.queue_redraw()


func _draw() -> void:
	for cell: Vector2i in cells:
		draw_rect(Rect2(Vector2(cell) * TILE, Vector2.ONE * TILE), Color.WHITE)


func _draw_lilies() -> void:
	for cell: Vector2i in cells:
		if HulkTiles.noise(cell, 3, 9) < LILY_SHARE:
			var frame: int = posmod(_bob + cell.x, 2)
			var box := Rect2(Vector2(cell) * TILE, Vector2.ONE * TILE)
			_lilies.draw_texture_rect_region(LILIES, box, Rect2(frame * TILE, 0, TILE, TILE))
