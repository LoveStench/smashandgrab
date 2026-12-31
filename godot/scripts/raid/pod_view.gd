class_name PodView
extends Node2D
## Emergency life pods (art bible fx_pod): the hatch set into the wall, from
## the front, the side or behind by the way its wall faces, and the code-drawn
## half-circle boarding zone in front. The zone's edge fills as the pod counts
## down; ready, the hatch opens on green and the zone pulses. The beacons flash while the alarm sounds,
## and once one pod is set off the others go dark. The pod in reach shows its
## F prompt.

const FRONT := preload("res://assets/art/raid/pods.png")
const SIDE := preload("res://assets/art/raid/pods_side.png")
const BACK := preload("res://assets/art/raid/pods_back.png")
const FRONT_SIZE := Vector2(96, 64)
const SIDE_SIZE := Vector2(32, 128)
const BACK_SIZE := Vector2(96, 32)
## From the bottom of the side picture up to the middle of the hatch.
const SIDE_FOOT := 52.0
## A pod that will not go any more.
const DARK := Color(0.4, 0.4, 0.45)
const HATCH := Color("c8d4e8")
const DEAD := Color("4a505c")
const READY := Color("8fe388")
const RING := Color(1, 1, 1, 0.35)
const PROGRESS := Color(1, 1, 1, 0.95)
const FLASH_SECONDS := 0.5
const ARC_POINTS := 40

var pods: PodSet
var radius: float = 96.0
## Pod in the player's reach (shows the prompt), or PodSet.NONE.
var highlight: int = PodSet.NONE
var _time: float = 0.0


func sync(pod_set: PodSet, zone_radius: float, reachable: int, delta: float) -> void:
	# Nothing moves until a pod is called.
	var still: bool = pods == pod_set and radius == zone_radius and highlight == reachable
	still = still and pod_set.active == PodSet.NONE
	pods = pod_set
	radius = zone_radius
	highlight = reachable
	_time += delta
	if not still:
		queue_redraw()


func _draw() -> void:
	if pods == null:
		return
	for i: int in pods.positions.size():
		var is_dead: bool = pods.active != PodSet.NONE and pods.active != i
		_draw_hatch(i, is_dead)
		if not is_dead:
			_draw_zone(i)
		_draw_label(i, is_dead)


## The hatch, set into its wall. A pod with no wall is seen from the front.
func _draw_hatch(i: int, is_dead: bool) -> void:
	var out: Vector2 = pods.facings[i]
	var at: Vector2 = pods.zone_origin(i)
	var tint: Color = DARK if is_dead else Color.WHITE
	var look: int = look_of(pods.active == i, pods.ready, _time)
	if absf(out.x) > 0.5:
		# The picture is of a wall to the west; one to the east is its mirror.
		draw_set_transform(at, 0.0, Vector2(signf(out.x), 1.0))
		var side := Rect2(Vector2(-SIDE_SIZE.x, SIDE_FOOT - SIDE_SIZE.y), SIDE_SIZE)
		_draw_look(SIDE, side, flat_look(look), tint)
		draw_set_transform(Vector2.ZERO)
	elif out.y < -0.5:
		var back := Rect2(at - Vector2(BACK_SIZE.x * 0.5, 0), BACK_SIZE)
		_draw_look(BACK, back, flat_look(look), tint)
	else:
		var front := Rect2(at - Vector2(FRONT_SIZE.x * 0.5, FRONT_SIZE.y), FRONT_SIZE)
		var from := Vector2(look % 2, look / 2) * FRONT_SIZE
		draw_texture_rect_region(FRONT, front, Rect2(from, FRONT_SIZE), tint)


func _draw_look(sheet: Texture2D, rect: Rect2, frame: int, tint: Color) -> void:
	draw_texture_rect_region(sheet, rect, Rect2(Vector2(frame * rect.size.x, 0), rect.size), tint)


## The side and back sheets have one called picture: waiting, called, ready.
static func flat_look(look: int) -> int:
	return ceili(look / 2.0)


## What a pod shows: 0 waiting, 1 and 2 called (the beacons take turns), 3 ready.
static func look_of(called: bool, is_ready: bool, time: float) -> int:
	if not called:
		return 0
	if is_ready:
		return 3
	return 1 if fmod(time, FLASH_SECONDS) < FLASH_SECONDS * 0.5 else 2


## The boarding zone: its rim, the countdown along it, then a pulse when ready.
func _draw_zone(i: int) -> void:
	var out: Vector2 = pods.facings[i]
	var half: float = PI if out == Vector2.ZERO else PI / 2.0
	var from: float = out.angle() - half
	var to: float = out.angle() + half
	var origin: Vector2 = pods.zone_origin(i)
	if pods.active != i:
		draw_arc(origin, radius, from, to, ARC_POINTS, RING, 1.0)
		return
	if not pods.ready:
		draw_arc(origin, radius, from, to, ARC_POINTS, RING, 2.0)
		var reached: float = lerpf(from, to, pods.progress())
		draw_arc(origin, radius, from, reached, ARC_POINTS, PROGRESS, 4.0)
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 6.0)
	draw_arc(origin, radius, from, to, ARC_POINTS, READY, 4.0)
	draw_arc(origin, radius * 0.5, from, to, ARC_POINTS, Color(READY, 0.08 + 0.1 * pulse), radius)


func _draw_label(i: int, is_dead: bool) -> void:
	var at: Vector2 = pods.positions[i] + pods.facings[i] * 40.0
	if is_dead:
		_label(at, "OFFLINE", DEAD)
	elif pods.active != i:
		var near: bool = i == highlight
		if near:
			_label(at, "EMERGENCY LIFE POD", Color.WHITE, Settings.key("interact"))
		else:
			_label(at, "LIFE POD", HATCH)
	elif pods.ready:
		_label(at, "BOARD HERE", READY)
	else:
		_label(at, "%d" % ceili(pods.seconds_left()), Color.WHITE)


func _label(at: Vector2, text: String, colour: Color, key: String = "") -> void:
	WorldTag.draw(self, at + Vector2(0, 8), text, colour, key)
