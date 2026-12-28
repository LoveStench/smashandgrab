class_name FaceButton
extends Button
## A button whose whole face is drawn by whoever makes it (Draft 70): a machine on
## the deck, a cartridge, a tile in the shop. `paint` gets the button, so it can
## ask is_hovered() and size; `extra` is room for whatever it shows.

var paint: Callable
var extra: Variant


static func make(parent: Node, box: Rect2, does: Callable, face: Callable) -> FaceButton:
	var made := FaceButton.new()
	made.theme_type_variation = &"FaceButton"
	made.focus_mode = Control.FOCUS_NONE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.position = box.position
	made.size = box.size
	made.paint = face
	if does.is_valid():
		made.pressed.connect(does)
	parent.add_child(made)
	return made


func area() -> Rect2:
	return Rect2(Vector2.ZERO, size)


func _draw() -> void:
	if paint.is_valid():
		paint.call(self)
