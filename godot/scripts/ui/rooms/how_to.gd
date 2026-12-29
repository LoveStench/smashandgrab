class_name HowTo
extends Control
## What a room is for, in three pictures (Draft 70). Only behind its "i": it never
## opens by itself. X, Esc or a click beside it closes it.

signal closed

const BOX := Rect2(200, 130, 560, 264)
const PICTURE := Vector2(132, 104)
const STEP := 173.0

var room: String = ""


func _ready() -> void:
	z_index = 12
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var x: Button = ScreenParts.button(self, "X", closed.emit)
	x.name = "Close"
	x.position = Vector2(BOX.end.x - 64, BOX.position.y + 20)
	x.size = Vector2(36, 36)
	hide()


func open(id: String) -> void:
	room = id
	show()
	queue_redraw()


func text() -> String:
	var words := PackedStringArray()
	for about: Array in RoomList.HOW.get(room, []):
		words.append(about[0])
	return "\n".join(words)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and not BOX.has_point(click.position):
		closed.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiStyle.SHADOW, 0.8))
	draw_rect(BOX, UiStyle.PLATE)
	Ink.edge(self, BOX, Color("5b646c"), 4.0)
	var head := Rect2(BOX.position + Vector2(28, 22), Vector2(400, 32))
	Ink.say(self, RoomList.TITLES[room], head, &"TitleM", UiStyle.PAPER, Ink.LEFT, 24)
	var steps: Array = RoomList.HOW[room]
	for k: int in steps.size():
		var at := BOX.position + Vector2(41 + STEP * k, 76)
		draw_rect(Rect2(at, PICTURE), UiStyle.SHADOW)
		var icon: String = steps[k][1]
		var zoom: float = 5.0 if UiIcons.has(icon) else 4.0
		Ink.icon(self, icon, at + PICTURE * 0.5, zoom)
		var words := Rect2(at + Vector2(-14, PICTURE.y + 12.0), Vector2(160, 60))
		Ink.wrap(self, steps[k][0], words, &"Label", UiStyle.PAPER, Ink.CENTRE, 3)
