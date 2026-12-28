class_name LevelBar
extends Control
## A row of ten blocks for a setting from 0 to 100, with a button at each end.
## Click or drag on the blocks, or press the buttons. Emits `moved`.

signal moved(value: int)

const SIDE := 26.0
const BLOCKS := 10

var value: int = 0
var _dragging: bool = false


func _init() -> void:
	size = Vector2(278, 26)


func _ready() -> void:
	_end("-", "Less", 0.0, -GameSettings.STEP)
	_end("+", "More", size.x - SIDE, GameSettings.STEP)


func _end(words: String, called: String, x: float, by: int) -> void:
	var made: Button = ScreenParts.button(
		self,
		words,
		func() -> void:
			_go(value + by),
		&"TabSmall",
	)
	made.name = called
	made.position.x = x
	made.size = Vector2(SIDE, 26)


func show_value(to: int) -> void:
	value = to
	queue_redraw()


func _go(to: int) -> void:
	var next: int = clampi(to, 0, 100)
	if next != value:
		show_value(next)
		moved.emit(next)


func _area() -> Rect2:
	return Rect2(SIDE + 6.0, 4.0, size.x - SIDE * 2.0 - 12.0, 18.0)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_dragging = click.pressed
	var mouse := event as InputEventMouse
	if mouse == null or not _dragging:
		return
	var along: float = (mouse.position.x - _area().position.x) / _area().size.x
	_go(clampi(ceili(along * BLOCKS), 0, BLOCKS) * GameSettings.STEP)
	accept_event()


func _draw() -> void:
	var area: Rect2 = _area()
	var step: float = area.size.x / BLOCKS
	for k: int in BLOCKS:
		var lit: bool = value >= (k + 1) * GameSettings.STEP
		var box := Rect2(area.position + Vector2(k * step, 0), Vector2(step - 2.0, area.size.y))
		draw_rect(box, UiStyle.BRAND if lit else UiStyle.PLATE_HOVER)
