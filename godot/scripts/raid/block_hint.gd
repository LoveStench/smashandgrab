class_name BlockHint
extends Node2D
## What is stopping you (Draft 81): push against a thing that blocks (a
## crate, a prop, a shut door, a vent, a gap) for a moment and the side of it
## you push on lights up. Plain walls say it themselves and stay dark.

const DELAY := 0.12
const FADE_IN := 12.0
const FADE_OUT := 6.0
const COLOUR := UiStyle.PAPER
const LINE := 2.0
const GLOW := 6.0

## Given a cell, the box of the thing blocking there, or an empty one.
var box_at: Callable
var _held: float = 0.0
var _alpha: float = 0.0
var _side := Rect2()


## `way` is the way the player pushes and gets nowhere (RaidPlayer.pushing).
func sync(at: Vector2, way: Vector2, radius: float, delta: float) -> void:
	var box := Rect2()
	if way != Vector2.ZERO:
		box = _box_ahead(at, way, radius)
	_held = _held + delta if box.has_area() else 0.0
	if _held > DELAY:
		_side = side_of(box, way)
		_alpha = minf(_alpha + FADE_IN * delta, 1.0)
	elif _alpha > 0.0:
		_alpha = maxf(_alpha - FADE_OUT * delta, 0.0)
	else:
		return
	queue_redraw()


func is_lit() -> bool:
	return _alpha > 0.0


## The line along the side of `box` that something moving `way` runs into.
static func side_of(box: Rect2, way: Vector2) -> Rect2:
	if way.x != 0.0:
		var x: float = box.position.x if way.x > 0.0 else box.end.x - LINE
		return Rect2(x, box.position.y, LINE, box.size.y)
	var y: float = box.position.y if way.y > 0.0 else box.end.y - LINE
	return Rect2(box.position.x, y, box.size.x, LINE)


## The thing in front of the player's middle, else at either shoulder.
func _box_ahead(at: Vector2, way: Vector2, radius: float) -> Rect2:
	var front: Vector2 = at + way * (radius + 2.0)
	for shoulder: float in [0.0, -0.9, 0.9]:
		var probe: Vector2 = front + way.orthogonal() * radius * shoulder
		var box: Rect2 = box_at.call(RoomGrid.world_to_cell(probe))
		if box.has_area():
			return box
	return Rect2()


func _draw() -> void:
	if _alpha <= 0.0:
		return
	draw_rect(_side.grow(GLOW * 0.5), Color(COLOUR, 0.18 * _alpha))
	draw_rect(_side, Color(COLOUR, 0.85 * _alpha))
