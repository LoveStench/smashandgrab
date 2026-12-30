class_name PodArrow
extends Control
## The HUD's pointer to the nearest life pod (Draft 40; the one set off, once
## there is one): an arrow inside the screen edge with the distance in metres
## (one tile each). It points the way to walk, and the distance is the walk (Draft
## 102, RouteGuide). Hidden while the pod is on screen and there is no long way round. The hulk's prize has one
## too, in another colour (Draft 68), and so has a bounty's item (Draft 101). Code-drawn
## (art bible hud_pod_arrow).

## Where the arrow may sit, clear of the HUD in the corners.
const FRAME := Rect2(70, 150, 760, 280)
const SCREEN := Rect2(0, 0, 960, 540)
const CENTRE := Vector2(480, 270)

## Two arrows closer than this are moved apart.
const APART := 54.0
## It nudges this far the way it points, this fast.
const NUDGE := 1.5
const NUDGE_SPEED := 6.0
## How fast it swings to a new way: this share of what is left each second.
const SWING := 10.0

var title: String = "POD"
var colour: Color = RaidPalette.OXYGEN
var offset := Vector2.ZERO
var urgent: bool = false

## The way it points now, and the way it is swinging to.
var _ahead := Vector2.ZERO
var _to := Vector2.ZERO
## The walk in pixels.
var _walk: float = 0.0
var _time: float = 0.0
var _aside := Vector2.ZERO


## `to_pod` is the way from the screen's centre to the pod, in pixels; `way` how to
## walk there. With none it points straight at it.
func point(to_pod: Vector2, is_urgent: bool, way: RouteGuide.Way = null) -> void:
	var was_shown: bool = visible
	var is_led: bool = way != null and way.ahead != Vector2.ZERO
	offset = to_pod
	urgent = is_urgent
	_walk = way.walk if is_led else to_pod.length()
	_to = way.ahead if is_led else to_pod.normalized()
	visible = not SCREEN.has_point(CENTRE + to_pod) or (is_led and not way.is_plain)
	if not is_led or not was_shown or _ahead == Vector2.ZERO:
		_ahead = _to
	queue_redraw()


func metres() -> int:
	return roundi(_walk / RoomGrid.TILE)


## Where the arrow is drawn: on the frame, the way it points.
func spot() -> Vector2:
	var reach: Vector2 = FRAME.size * 0.5
	var middle: Vector2 = FRAME.get_center()
	var scale_x: float = reach.x / maxf(absf(_ahead.x), 0.001)
	var scale_y: float = reach.y / maxf(absf(_ahead.y), 0.001)
	return middle + _ahead * minf(scale_x, scale_y) + _aside


## Gives way to `other` where both point the same way: below it, or above it
## in the lower half.
func step_aside_for(other: PodArrow) -> void:
	step_aside_for_all([other])


## The same for several. It keeps to one way, so clearing one never puts it back on
## another.
func step_aside_for_all(others: Array[PodArrow]) -> void:
	_aside = Vector2.ZERO
	var down: float = 0.0
	for turn: int in others.size():
		for other: PodArrow in others:
			if not other.visible or spot().distance_to(other.spot()) >= APART:
				continue
			if down == 0.0:
				down = 1.0 if other.spot().y < CENTRE.y else -1.0
			_aside.y += other.spot().y + down * APART - spot().y


## The middle of the distance label: behind the arrow, further back when the
## arrow points sideways (the label is wide).
func label_spot() -> Vector2:
	var ahead: Vector2 = _ahead
	var words: float = HudParts.wide(_line())
	return spot() - ahead * lerpf(26.0, maxf(52.0, words * 0.5 + 20.0), absf(ahead.x))


func _line() -> String:
	return "%s %d m" % [title, metres()]


func _process(delta: float) -> void:
	_time += delta
	if visible:
		var turn: float = _ahead.angle_to(_to) * minf(SWING * delta, 1.0)
		_ahead = _ahead.rotated(turn).normalized()
		queue_redraw()


func _draw() -> void:
	var ahead: Vector2 = _ahead
	var ink: Color = colour
	if urgent:
		ink = colour.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0))
	var nudge: float = NUDGE + NUDGE * sin(_time * NUDGE_SPEED)
	HudParts.arrow(self, spot() + ahead * nudge, ahead, ink)
	var foot: Vector2 = label_spot() + Vector2(0, 4)
	HudParts.words(self, foot, _line(), ink, UiStyle.SMALL, HORIZONTAL_ALIGNMENT_CENTER)
