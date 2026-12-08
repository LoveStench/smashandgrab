class_name PodView
extends Node2D
## Code-drawn escape pods (placeholder; art bible fx_pod): a hatch, the zone
## ring, and the launch timer as an arc that fills while the player stands in
## the zone. The beacon blinks while the alarm sounds.

const HULL := Color("8a93a6")
const HULL_DARK := Color("3a4050")
const HATCH := Color("c8d4e8")
const RING := Color(1, 1, 1, 0.35)
const PROGRESS := Color(1, 1, 1, 0.95)
const BEACON := Color("ffffff")

var pods: PodSet
var radius: float = 48.0
var _time: float = 0.0


func sync(pod_set: PodSet, zone_radius: float, delta: float) -> void:
	pods = pod_set
	radius = zone_radius
	_time += delta
	queue_redraw()


func _draw() -> void:
	if pods == null:
		return
	for i: int in pods.positions.size():
		var at: Vector2 = pods.positions[i]
		draw_rect(Rect2(at - Vector2(16, 16), Vector2(32, 32)), HULL_DARK)
		draw_rect(Rect2(at - Vector2(14, 14), Vector2(28, 28)), HULL)
		draw_circle(at, 8.0, HATCH)
		draw_arc(at, radius, 0.0, TAU, 48, RING, 1.0)
		var fraction: float = pods.progress[i] / pods.launch_seconds()
		if fraction > 0.0:
			draw_arc(at, radius, -PI / 2, -PI / 2 + TAU * fraction, 48, PROGRESS, 3.0)
		if pods.alarm_active() and fmod(_time, 0.5) < 0.25:
			draw_circle(at + Vector2(0, -20), 3.0, BEACON)
