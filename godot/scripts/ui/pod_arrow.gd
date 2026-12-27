class_name PodArrow
extends Control
## The HUD's pointer to the nearest life pod (Draft 40; the one set off, once
## there is one): an arrow inside the screen edge with the distance in metres
## (one tile each). Hidden while the pod is on screen. Code-drawn
## (art bible hud_pod_arrow).

## Where the arrow may sit, clear of the HUD in the corners.
const FRAME := Rect2(70, 130, 780, 300)
const SCREEN := Rect2(0, 0, 960, 540)
const CENTRE := Vector2(480, 270)

var offset := Vector2.ZERO
var urgent: bool = false

var _time: float = 0.0


## `to_pod` is the way from the screen's centre to the pod, in pixels.
func point(to_pod: Vector2, is_urgent: bool) -> void:
	offset = to_pod
	urgent = is_urgent
	visible = not SCREEN.has_point(CENTRE + to_pod)
	queue_redraw()


func metres() -> int:
	return roundi(offset.length() / RoomGrid.TILE)


## Where the arrow is drawn: the way to the pod, cut off at the frame.
func spot() -> Vector2:
	var reach: Vector2 = FRAME.size * 0.5
	var middle: Vector2 = FRAME.get_center()
	var scale_x: float = reach.x / maxf(absf(offset.x), 0.001)
	var scale_y: float = reach.y / maxf(absf(offset.y), 0.001)
	return middle + offset * minf(minf(scale_x, scale_y), 1.0)


## The middle of the distance label: behind the arrow, further back when the
## arrow points sideways (the label is wide).
func label_spot() -> Vector2:
	var ahead: Vector2 = offset.normalized()
	return spot() - ahead * lerpf(20.0, 48.0, absf(ahead.x))


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	var at: Vector2 = spot()
	var ahead: Vector2 = offset.normalized()
	var side: Vector2 = ahead.orthogonal()
	var colour: Color = RaidPalette.OXYGEN
	if urgent:
		colour = colour.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0))
	var points := PackedVector2Array(
		[at + ahead * 12.0, at - ahead * 6.0 + side * 8.0, at - ahead * 6.0 - side * 8.0]
	)
	draw_colored_polygon(points, colour)
	draw_polyline(points + PackedVector2Array([points[0]]), Color.BLACK, 1.5)
	var font: Font = get_theme_font(&"font", &"Label")
	var line: String = "POD %d m" % metres()
	var text_at: Vector2 = label_spot() + Vector2(-40, 4)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(font, text_at, line, middle, 80, UiStyle.SMALL, 4, UiStyle.INK)
	draw_string(font, text_at, line, middle, 80, UiStyle.SMALL, colour)
