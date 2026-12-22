class_name NpcPortrait
extends Control
## The NPC portrait placeholder on the COMMS tab (manifest-free, code-drawn;
## art bible `ui_portrait_*`): a square frame (64 and 36 px) with scanlines and the
## NPC's initials, until the UI pass brings a real portrait.

const EDGE := Color("262a33")
const LINE_A := Color("1a1d25")
const LINE_B := Color("14161d")
const INK := Color("55585f")
const SCAN := 4

var initials: String = "":
	set(value):
		initials = value
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	for y: int in range(0, int(size.y), SCAN):
		draw_rect(Rect2(0, y, size.x, SCAN), LINE_A if (y / SCAN) % 2 == 0 else LINE_B)
	draw_rect(rect, EDGE, false, 2.0)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = roundi(size.y * 0.3)
	var width: float = font.get_string_size(initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font,
		Vector2((size.x - width) * 0.5, size.y * 0.5 + font_size * 0.35),
		initials,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		INK,
	)
