class_name GunSlot
extends Control
## One of the two guns on the HUD: its picture, with its key and name under it.
## The one in hand is bright; the other is dim.

const PICTURE := Rect2(0, 0, 112, 36)
const NAME_Y := 50.0
const OUTLINE := 4

var text: String = "":
	set(value):
		text = value
		queue_redraw()
var picture: Texture2D:
	set(value):
		picture = value
		queue_redraw()


## `size` twice over when it fits, so the pixels stay square.
func _draw() -> void:
	if picture != null:
		var drawn: Vector2 = picture.get_size() * 2.0
		if drawn.x > PICTURE.size.x or drawn.y > PICTURE.size.y + 12.0:
			drawn *= 0.5
		draw_texture_rect(picture, Rect2(Vector2(0, PICTURE.end.y - drawn.y), drawn), false)
	var font: Font = get_theme_font(&"font", &"Label")
	var at := Vector2(0, NAME_Y)
	draw_string_outline(font, at, text, 0, -1, UiStyle.SMALL, OUTLINE, UiStyle.INK)
	draw_string(font, at, text, 0, -1, UiStyle.SMALL, UiStyle.PAPER)
