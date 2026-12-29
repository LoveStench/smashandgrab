class_name CaptainView
extends Node2D
## The captain's yellow ring, which empties as it is hurt (under the swarm), and
## the crown over its head (above the swarm; at the screen's edge while it is out
## of sight). Code-drawn (art bible fx_captain).

const RING_GAP := 9.0
const RING_WIDTH := 3.0
const EDGE := Rect2(-440, -166, 844, 340)
const LIFT := 16.0
## The crown, in pixels from its middle.
const CROWN: Array[Vector2] = [
	Vector2(-9, 5),
	Vector2(-10, -6),
	Vector2(-4, 0),
	Vector2(0, -8),
	Vector2(4, 0),
	Vector2(10, -6),
	Vector2(9, 5),
]
const SCREEN := Rect2(-480, -270, 960, 540)

var captain: Captain
var player: RaidPlayer
## The ring, not the crown.
var below: bool = false

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if visible or captain.is_alive():
		visible = captain.is_alive()
		queue_redraw()


func _draw() -> void:
	if below:
		_draw_ring()
	else:
		_draw_crown()


func _draw_ring() -> void:
	var reach: float = captain.radius + RING_GAP
	draw_arc(captain.at, reach, 0.0, TAU, 48, Color(UiStyle.INK, 0.8), RING_WIDTH + 3.0)
	draw_arc(captain.at, reach, 0.0, TAU, 48, Color(UiStyle.BRAND, 0.3), RING_WIDTH)
	var from: float = -PI * 0.5
	draw_arc(captain.at, reach, from, from + TAU * captain.left, 48, UiStyle.BRAND, RING_WIDTH)


func _draw_crown() -> void:
	var middle: Vector2 = player.camera.get_screen_center_position()
	var off: Vector2 = captain.at - middle
	if SCREEN.has_point(off):
		var bob: float = roundf(sin(_time * 4.0) * 2.0)
		_crown(captain.at + Vector2(0, -captain.radius * 1.4 - LIFT + bob))
		return
	var spot: Vector2 = middle + edge_spot(off)
	_crown(spot)
	var ahead: Vector2 = off.normalized()
	var tip: Vector2 = spot + ahead * 24.0
	var side: Vector2 = ahead.orthogonal() * 6.0
	var points := PackedVector2Array([tip, tip - ahead * 9.0 + side, tip - ahead * 9.0 - side])
	draw_colored_polygon(points, UiStyle.BRAND)


## Where the way to `off` (from the screen's centre) leaves the frame.
static func edge_spot(off: Vector2) -> Vector2:
	var middle: Vector2 = EDGE.get_center()
	var way: Vector2 = off - middle
	var across: float = EDGE.size.x * 0.5 / maxf(absf(way.x), 0.001)
	var down: float = EDGE.size.y * 0.5 / maxf(absf(way.y), 0.001)
	return (middle + way * minf(minf(across, down), 1.0)).round()


func _crown(at: Vector2) -> void:
	var points := PackedVector2Array()
	for corner: Vector2 in CROWN:
		points.append(at.round() + corner)
	draw_colored_polygon(points, UiStyle.BRAND)
	draw_polyline(points + PackedVector2Array([points[0]]), UiStyle.INK, 2.0)
