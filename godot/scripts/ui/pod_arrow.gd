class_name PodArrow
extends Control
## One of the HUD's way-finders (Drafts 105 and 106): an arrow at the edge of the
## screen on the side of the exit to take, what it leads to and how far the walk is in
## metres (one tile each). To the nearest life pod (Draft 40; the one set off, once
## there is one), the hulk's prize (Draft 68) and a bounty's item (Draft 101). It has
## one place for each exit of a room, so it moves only when you enter another room or
## the way changes. With no exit to take it points at the thing, in eight directions.
## Hidden while the thing is on screen and there is no long way round. Code-drawn (art
## bible hud_pod_arrow).

const SCREEN := Rect2(0, 0, 960, 540)
const CENTRE := Vector2(480, 270)
## The middle of each edge, clear of the plates, the horde's bar and the wave arrows.
const LEFT := Vector2(76, 270)
const RIGHT := Vector2(800, 270)
const TOP := Vector2(480, 57)
const BOTTOM := Vector2(480, 498)
## How far along the edge the exits of a big room go.
const REACH := Vector2(240, 110)
## Two that take the same exit stand this far apart.
const ROW := 20.0
const ARROW := Vector2(20, 18)
## From the arrow's middle to its words, and down to their baseline.
const TEXT_X := 16.0
const BASELINE := 4.0
const QUIET := 0.9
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
## Which line it is on where others take the same exit, 0 for the first.
var line: int = 0:
	set(value):
		if value != line:
			line = value
			queue_redraw()

## The way it points: at an exit's wall, or one of eight.
var _ahead := Vector2.ZERO
## Where along the edge, -1 to 1.
var _along: float = 0.0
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
	if is_led and way.exit != null:
		_ahead = Vector2(way.exit.side)
		_along = way.exit.along
	else:
		_turn_to(way.ahead if is_led else to_pod.normalized())
		_along = 0.0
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


## The middle of the arrow on the screen.
func spot() -> Vector2:
	return edge() + Vector2(0, -ROW if _side() == Vector2.DOWN else ROW) * line


## The place at the screen's edge that its exit has.
func edge() -> Vector2:
	match _side():
		Vector2.LEFT:
			return LEFT + Vector2(0, REACH.y * _along)
		Vector2.UP:
			return TOP + Vector2(REACH.x * _along, 0)
		Vector2.DOWN:
			return BOTTOM + Vector2(REACH.x * _along, 0)
	return RIGHT + Vector2(0, REACH.y * _along)


func _side() -> Vector2:
	if absf(_ahead.x) >= absf(_ahead.y) - 0.01:
		return Vector2.LEFT if _ahead.x < 0.0 else Vector2.RIGHT
	return Vector2.UP if _ahead.y < 0.0 else Vector2.DOWN


## Gives those that share an edge place a line each, in the order given.
static func stack(arrows: Array[PodArrow]) -> void:
	var taken: Dictionary[Vector2, int] = { }
	for arrow: PodArrow in arrows:
		if arrow.visible:
			var at: Vector2 = arrow.edge().round()
			arrow.line = taken.get(at, 0)
			taken[at] = arrow.line + 1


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
	var at: Vector2 = spot()
	HudParts.arrow(self, at, _ahead, ink, ARROW)
	var is_right: bool = _side() == Vector2.RIGHT
	var from: Vector2 = at + Vector2(-TEXT_X if is_right else TEXT_X, BASELINE)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if is_right else HORIZONTAL_ALIGNMENT_LEFT
	HudParts.words(self, from, words(), ink, UiStyle.SMALL, align)
