class_name PodArrow
extends Control
## The HUD's pointer to the nearest life pod (Draft 40; the one set off, once
## there is one): an arrow inside the screen edge with the distance in metres
## (one tile each). Hidden while the pod is on screen. The hulk's prize has one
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
	var ahead: Vector2 = offset.normalized()
	var words: float = HudParts.wide(_line())
	return spot() - ahead * lerpf(26.0, maxf(52.0, words * 0.5 + 20.0), absf(ahead.x))


func _line() -> String:
	return "%s %d m" % [title, metres()]


func _process(delta: float) -> void:
	_time += delta
	if visible:
		queue_redraw()


func _draw() -> void:
	var ahead: Vector2 = offset.normalized()
	var ink: Color = colour
	if urgent:
		ink = colour.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0))
	var nudge: float = NUDGE + NUDGE * sin(_time * NUDGE_SPEED)
	HudParts.arrow(self, spot() + ahead * nudge, ahead, ink)
	var foot: Vector2 = label_spot() + Vector2(0, 4)
	HudParts.words(self, foot, _line(), ink, UiStyle.SMALL, HORIZONTAL_ALIGNMENT_CENTER)
