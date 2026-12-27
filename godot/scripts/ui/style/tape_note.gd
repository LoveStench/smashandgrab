class_name TapeNote
extends Control
## A strip of tape with the crew's handwriting. Jokes and notes only: nothing
## the player must read, and none in the raid.

const PAD := 10.0
const TEAR := 3.0

@export var words: String = "":
	set(value):
		words = value
		update_minimum_size()
		queue_redraw()
@export var font_size: int = UiStyle.NOTE
## Keep it between -4 and 4.
@export_range(-4.0, 4.0) var tilt: float = -2.0:
	set(value):
		tilt = value
		rotation_degrees = value


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotation_degrees = tilt


func _get_minimum_size() -> Vector2:
	var font: Font = get_theme_font(&"font", &"TapeText")
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return Vector2(ceilf(wide) + PAD * 2.0, font_size + 10.0)


func _draw() -> void:
	var area: Vector2 = get_minimum_size()
	draw_colored_polygon(torn(area), UiStyle.TAPE)
	var font: Font = get_theme_font(&"font", &"TapeText")
	var at := Vector2(PAD, roundf(area.y * 0.5 + font_size * 0.36))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiStyle.INK)


## A strip whose two ends are torn in steps of 3 px.
static func torn(area: Vector2) -> PackedVector2Array:
	var made := PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0.0)])
	var steps: int = int(area.y / TEAR)
	for k: int in range(1, steps):
		made.append(Vector2(area.x - (TEAR if k % 2 == 1 else 0.0), k * TEAR))
	made.append(area)
	made.append(Vector2(0.0, area.y))
	for k: int in range(steps - 1, 0, -1):
		made.append(Vector2(TEAR if k % 2 == 1 else 0.0, k * TEAR))
	return made
