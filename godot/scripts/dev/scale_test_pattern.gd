extends Node2D
## Dev-only test pattern for checking upscaling: a 32px tile checkerboard with
## one-pixel lines and dots. Uneven pixel widths or blur show up immediately.
## Replaced by the raid sandbox in Stage 1.

const TILE := 32
const COLS := 30
const ROWS := 17
const DARK := Color(0.12, 0.12, 0.16)
const LIGHT := Color(0.2, 0.2, 0.26)
const LINE := Color(0.9, 0.9, 0.9)
const DOT := Color(1.0, 0.35, 0.1)


func _draw() -> void:
	for y: int in ROWS:
		for x: int in COLS:
			var colour: Color = DARK if (x + y) % 2 == 0 else LIGHT
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), colour)
	_draw_pixel_marks()


func _draw_pixel_marks() -> void:
	for x: int in range(0, COLS * TILE, TILE):
		draw_rect(Rect2(x, 0, 1, ROWS * TILE), LINE)
	for i: int in range(0, 960, 3):
		draw_rect(Rect2(i, 270, 1, 1), DOT)
