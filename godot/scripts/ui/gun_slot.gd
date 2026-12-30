class_name GunSlot
extends Control
## One of the two guns on the HUD, on a plate: its picture, with its key and name
## under it. The one in hand is bright and underlined; the other is dim.

const PLATE := Rect2(0, 0, 120, 58)
## The sheets leave room over and under a gun, so this reaches past the plate.
const PICTURE := Rect2(4, -2, 112, 48)
const NAME_AT := Vector2(8, 52)
## The picture of the gun not in hand is this faint.
const IDLE_ALPHA := 0.4

var text: String = "":
	set(value):
		text = value
		queue_redraw()
var picture: Texture2D:
	set(value):
		picture = value
		queue_redraw()
var in_hand: bool = true:
	set(value):
		in_hand = value
		queue_redraw()


func _draw() -> void:
	HudParts.plate(self, PLATE)
	if picture != null:
		var drawn: Vector2 = picture.get_size()
		var at := Vector2(PICTURE.position.x, PICTURE.end.y - drawn.y)
		var tint := Color(1, 1, 1, 1.0 if in_hand else IDLE_ALPHA)
		draw_texture_rect(picture, Rect2(at, drawn), false, tint)
	var ink: Color = UiStyle.PAPER if in_hand else UiStyle.MUTE
	var room: float = PLATE.size.x - NAME_AT.x * 2.0
	draw_string(UiStyle.font(), NAME_AT, text, HORIZONTAL_ALIGNMENT_LEFT, room, UiStyle.SMALL, ink)
	if in_hand:
		draw_rect(Rect2(2, PLATE.end.y - 3, PLATE.size.x - 4, 2), UiStyle.PAPER)
