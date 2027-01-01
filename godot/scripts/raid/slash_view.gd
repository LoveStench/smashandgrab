class_name SlashView
extends Node2D
## The slash (Draft 68, art bible fx_melee_swing): a thick yellow and cream
## crescent that sweeps across the arc and thins out, never magenta. A child of
## the player, so it stays with them, and under enemy fire, so it never hides a
## bullet it did not cut. Code-drawn.

const SECONDS := 0.2
const STEPS := 16
## How far each layer lies from the reach, and how thick it is in the middle.
const EDGE := Vector2(9.0, 24.0)
const BLADE := Vector2(4.0, 17.0)

var def: MeleeDef
## Gear makes it reach further.
var reach_scale: float = 1.0

var _age: float = INF
var _facing := Vector2.RIGHT


func swing(facing: Vector2) -> void:
	_age = 0.0
	_facing = facing
	visible = true
	queue_redraw()


func is_showing() -> bool:
	return _age < SECONDS


func _process(delta: float) -> void:
	if not is_showing():
		return
	_age += delta
	visible = is_showing()
	global_rotation = _facing.angle()
	queue_redraw()


func _draw() -> void:
	if not is_showing() or def == null:
		return
	var t: float = _age / SECONDS
	var fade: float = 1.0 - maxf(t - 0.4, 0.0) / 0.6
	var arc: float = deg_to_rad(def.arc_degrees)
	var reach: float = def.reach * reach_scale
	var edge: PackedVector2Array = crescent(t, arc, reach + EDGE.x, EDGE.y)
	var blade: PackedVector2Array = crescent(t, arc, reach + BLADE.x, BLADE.y)
	draw_colored_polygon(edge, Color(UiStyle.BRAND, fade))
	draw_colored_polygon(blade, Color(UiStyle.PAPER, fade))


## The blade so far: it has swept a third of the way round by the first tick.
## `outer` is how far out it reaches and `widest` how thick it is in the middle.
static func crescent(t: float, arc: float, outer: float, widest: float) -> PackedVector2Array:
	var from: float = -arc * 0.5
	var to: float = from + arc * clampf(t * 3.0 + 0.3, 0.0, 1.0)
	var points := PackedVector2Array()
	for k: int in STEPS + 1:
		points.append(Vector2.from_angle(lerpf(from, to, float(k) / STEPS)) * outer)
	for k: int in range(STEPS - 1, 0, -1):
		var share: float = float(k) / STEPS
		var thick: float = widest * sin(PI * share) * (1.0 - t * 0.5)
		points.append(Vector2.from_angle(lerpf(from, to, share)) * (outer - thick))
	return points
