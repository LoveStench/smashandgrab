class_name GunSlot
extends Control
## One of the two guns on the HUD, on a plate: its picture, with its key and name
## under it. The one in hand is bright and underlined; the other is dim. The
## plate is as wide as a long name needs.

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


func wide() -> float:
	return maxf(PLATE.size.x, ceilf(HudParts.wide(text)) + NAME_AT.x * 2.0)


func _draw() -> void:
	var plate := Rect2(PLATE.position, Vector2(wide(), PLATE.size.y))
	HudParts.plate(self, plate)
	if picture != null:
		var drawn: Vector2 = picture.get_size()
		var at := Vector2(roundf((plate.size.x - drawn.x) * 0.5), PICTURE.end.y - drawn.y)
		var tint := Color(1, 1, 1, 1.0 if in_hand else IDLE_ALPHA)
		draw_texture_rect(picture, Rect2(at, drawn), false, tint)
	var ink: Color = UiStyle.PAPER if in_hand else UiStyle.MUTE
	var left := HORIZONTAL_ALIGNMENT_LEFT
	HudParts.words(self, NAME_AT, text, ink, UiStyle.SMALL, left, 0)
	if in_hand:
		draw_rect(Rect2(2, PLATE.end.y - 3, plate.size.x - 4, 2), UiStyle.PAPER)
