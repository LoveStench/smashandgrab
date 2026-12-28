class_name NpcPortrait
extends Control
## The NPC portrait placeholder on the COMMS tab (manifest-free, code-drawn;
## art bible `ui_portrait_*`): a square frame (64 and 36 px) with scanlines and the
## NPC's initials, until the UI pass brings a real portrait.

const EDGE := UiStyle.SEAM
const LINE_A := UiStyle.PLATE
const LINE_B := UiStyle.WELL
const SCAN := 4

var accent: Color = UiStyle.MUTE:
	set(value):
		accent = value
		queue_redraw()
var initials: String = "":
	set(value):
		initials = value
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	for y: int in range(0, int(size.y), SCAN):
		draw_rect(Rect2(0, y, size.x, SCAN), LINE_A if (y / SCAN) % 2 == 0 else LINE_B)
	draw_rect(rect, EDGE, false, 2.0)
	var font: Font = get_theme_font(&"font", &"TitleM")
	var font_size: int = UiStyle.TITLE_M if size.y > 48.0 else UiStyle.TITLE_S
	var width: float = font.get_string_size(initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font,
		Vector2(roundf((size.x - width) * 0.5), roundf(size.y * 0.5 + font_size * 0.36)),
		initials,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		accent,
	)
