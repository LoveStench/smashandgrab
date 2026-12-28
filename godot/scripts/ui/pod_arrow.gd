class_name PodArrow
extends Control
## The HUD's pointer to the nearest life pod (Draft 40; the one set off, once
## there is one): an arrow inside the screen edge with the distance in metres
## (one tile each). Hidden while the pod is on screen. The hulk's prize has one
## too, in another colour (Draft 68). Code-drawn
## (art bible hud_pod_arrow).

## Where the arrow may sit, clear of the HUD in the corners.
const FRAME := Rect2(70, 130, 780, 300)
const SCREEN := Rect2(0, 0, 960, 540)
const CENTRE := Vector2(480, 270)

## Two arrows closer than this are moved apart.
const APART := 54.0
## Room for the words.
const WIDE := 200.0

var title: String = "POD"
var colour: Color = RaidPalette.OXYGEN
var offset := Vector2.ZERO
var urgent: bool = false

var _time: float = 0.0
var _aside := Vector2.ZERO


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
	return middle + offset * minf(minf(scale_x, scale_y), 1.0) + _aside


## Gives way to `other` where both point the same way: below it, or above it
## in the lower half.
func step_aside_for(other: PodArrow) -> void:
	_aside = Vector2.ZERO
	if not other.visible or spot().distance_to(other.spot()) >= APART:
		return
	var down: float = 1.0 if other.spot().y < CENTRE.y else -1.0
	_aside = Vector2(0, other.spot().y + down * APART - spot().y)


## The middle of the distance label: behind the arrow, further back when the
## arrow points sideways (the label is wide).
func label_spot() -> Vector2:
	var ahead: Vector2 = offset.normalized()
	var words: float = UiStyle.font().get_string_size(_line(), 0, -1, UiStyle.SMALL).x
	return spot() - ahead * lerpf(20.0, maxf(48.0, words * 0.5 + 14.0), absf(ahead.x))


func _line() -> String:
	return "%s %d m" % [title, metres()]


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	var at: Vector2 = spot()
	var ahead: Vector2 = offset.normalized()
	var side: Vector2 = ahead.orthogonal()
	var ink: Color = colour
	if urgent:
		ink = colour.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0))
	var points := PackedVector2Array(
		[at + ahead * 12.0, at - ahead * 6.0 + side * 8.0, at - ahead * 6.0 - side * 8.0]
	)
	draw_colored_polygon(points, ink)
	draw_polyline(points + PackedVector2Array([points[0]]), Color.BLACK, 1.5)
	var font: Font = get_theme_font(&"font", &"Label")
	var line: String = _line()
	var text_at: Vector2 = label_spot() + Vector2(-WIDE * 0.5, 4)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(font, text_at, line, middle, WIDE, UiStyle.SMALL, 4, UiStyle.INK)
	draw_string(font, text_at, line, middle, WIDE, UiStyle.SMALL, ink)
