class_name PodView
extends Node2D
## Code-drawn emergency life pods (placeholder; art bible fx_pod): a hatch in
## a hazard-striped frame set into the wall, and the half-circle boarding zone
## in front. The zone's edge fills as the pod counts down; ready, the hatch
## glows green and the zone pulses. The beacon flashes while the alarm sounds,
## and once one pod is set off the others go dark. The pod in reach shows its
## F prompt.

const HULL := Color("8a93a6")
const HULL_DARK := Color("3a4050")
const HATCH := Color("c8d4e8")
const DEAD := Color("4a505c")
const HAZARD := Color("ffcc33")
const READY := Color("8fe388")
const RING := Color(1, 1, 1, 0.35)
const PROGRESS := Color(1, 1, 1, 0.95)
const BEACON := Color("ff5a5a")
const FRAME := Vector2(72, 30)
const FONT_SIZE := 12
const ARC_POINTS := 40

var pods: PodSet
var radius: float = 96.0
## Pod in the player's reach (shows the prompt), or PodSet.NONE.
var highlight: int = PodSet.NONE
var _time: float = 0.0


func sync(pod_set: PodSet, zone_radius: float, reachable: int, delta: float) -> void:
	pods = pod_set
	radius = zone_radius
	highlight = reachable
	_time += delta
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


## The frame lies in the wall, turned to face out of it.
func _draw_hatch(i: int, is_dead: bool) -> void:
	var out: Vector2 = pods.facings[i]
	var turn: float = (out.angle() - PI / 2.0) if out != Vector2.ZERO else 0.0
	draw_set_transform(pods.zone_origin(i), turn)
	var frame := Rect2(Vector2(-FRAME.x * 0.5, -FRAME.y), FRAME)
	draw_rect(frame, Color.BLACK)
	draw_rect(frame.grow(-1.0), HULL_DARK)
	for k: int in 2:
		_draw_stripes(frame.position.x + 2.0 + k * (FRAME.x - 14.0), is_dead)
	var door := Rect2(-22, -FRAME.y + 3, 44, FRAME.y - 4)
	draw_rect(door, DEAD if is_dead else HULL)
	var lit: Color = HATCH
	if is_dead:
		lit = HULL_DARK
	elif pods.ready:
		lit = READY.lerp(Color.WHITE, 0.4 + 0.4 * sin(_time * 8.0))
	draw_circle(door.get_center(), 9.0, HULL_DARK)
	draw_circle(door.get_center(), 7.0, lit)
	if pods.active == i and fmod(_time, 0.5) < 0.25:
		for x: float in [-28.0, 28.0]:
			draw_circle(Vector2(x, -FRAME.y - 2.0), 5.0, READY if pods.ready else BEACON)
	draw_set_transform(Vector2.ZERO)


func _draw_stripes(x: float, is_dead: bool) -> void:
	for k: int in 3:
		var y: float = -FRAME.y + 4.0 + k * 9.0
		draw_rect(Rect2(x, y, 10, 4), DEAD if is_dead else HAZARD)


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
		_label(at, "F  EMERGENCY LIFE POD" if near else "LIFE POD", Color.WHITE if near else HATCH)
	elif pods.ready:
		_label(at, "BOARD HERE", READY)
	else:
		_label(at, "%d" % ceili(pods.seconds_left()), Color.WHITE)


func _label(at: Vector2, text: String, colour: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var spot := Vector2(at.x - wide * 0.5, at.y + 4.0).round()
	draw_rect(Rect2(spot + Vector2(-4, -12), Vector2(wide + 8, 16)), Color(0, 0, 0, 0.7))
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)
