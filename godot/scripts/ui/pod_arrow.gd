class_name PodArrow
extends Control
## One line of the HUD's way-finder, beside the status plate (Draft 105): a small arrow
## that turns on the spot, what it leads to and how far the walk is in metres (one tile
## each). To the nearest life pod (Draft 40; the one set off, once there is one), the
## hulk's prize (Draft 68) and a bounty's item (Draft 101), each on a line of its own that
## never moves. It points the way to walk (Draft 102, RouteGuide), in eight directions,
## so it stands still while you do much the same thing. Hidden while the thing is on
## screen and there is no long way round. Code-drawn (art bible hud_pod_arrow).

const SCREEN := Rect2(0, 0, 960, 540)
const CENTRE := Vector2(480, 270)
## The top left of the first line, and from one to the next.
const LIST_AT := Vector2(210, 5)
const ROW := 20.0
const ARROW := Vector2(15, 14)
const ARROW_X := 9.0
const TEXT_X := 22.0
const BASELINE := 14.0
## Quiet beside the plates; the pod you set off is not.
const QUIET := 0.8
const TURN := TAU / 8.0
## The way has to be this far past halfway to the next direction to turn the arrow.
const STICKY := 0.14
## Far off, the distance goes in steps of this.
const METRES_STEP := 5
const NEAR_METRES := 20

var title: String = "POD"
var colour: Color = RaidPalette.OXYGEN
var offset := Vector2.ZERO
var urgent: bool = false
## Which line it is on, 0 at the top.
var line: int = 0

## The way it points, one of eight.
var _ahead := Vector2.ZERO
## The walk in pixels.
var _walk: float = 0.0
var _time: float = 0.0


## `to_pod` is the way from the screen's centre to the pod, in pixels; `way` how to
## walk there. With none it points straight at it.
func point(to_pod: Vector2, is_urgent: bool, way: RouteGuide.Way = null) -> void:
	var is_led: bool = way != null and way.ahead != Vector2.ZERO
	offset = to_pod
	urgent = is_urgent
	_walk = way.walk if is_led else to_pod.length()
	visible = not SCREEN.has_point(CENTRE + to_pod) or (is_led and not way.is_plain)
	_turn_to(way.ahead if is_led else to_pod.normalized())
	queue_redraw()


func _turn_to(to: Vector2) -> void:
	if to == Vector2.ZERO:
		return
	if _ahead == Vector2.ZERO or absf(_ahead.angle_to(to)) > TURN * 0.5 + STICKY:
		_ahead = Vector2.from_angle(snappedf(to.angle(), TURN))


## The way it points.
func ahead() -> Vector2:
	return _ahead


func metres() -> int:
	return roundi(_walk / RoomGrid.TILE)


## The top left of its line.
func spot() -> Vector2:
	return LIST_AT + Vector2(0, ROW * line)


func words() -> String:
	var far: int = metres()
	return "%s %d m" % [title, far if far < NEAR_METRES else snappedi(far, METRES_STEP)]


## Only the pod you set off moves by itself.
func _process(delta: float) -> void:
	if visible and urgent:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var ink := Color(colour, QUIET)
	if urgent:
		ink = colour.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0))
	HudParts.arrow(self, spot() + Vector2(ARROW_X, ROW * 0.5), _ahead, ink, ARROW)
	HudParts.words(self, spot() + Vector2(TEXT_X, BASELINE), words(), ink)
