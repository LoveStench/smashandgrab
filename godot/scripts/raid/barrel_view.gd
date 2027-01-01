class_name BarrelView
extends Node2D
## The Scorpion set at work (art bible fx_barrel): the trail of yourself you leave while
## you charge, and the bodies you send flying. Code-drawn from the sheets in the raid.

const TRAIL_SECONDS := 0.28
const TRAIL_STEP := 14.0
const TRAIL := Color("9fd3e6")
const SPIN := 18.0
const STREAK := 24.0


class Ghost:
	extends RefCounted
	var at := Vector2.ZERO
	var turn: float = 0.0
	var frame: int = 0
	var age: float = 0.0


var barrel: Barrel
var player: RaidPlayer
var sprite: Sprite2D
## Takes a creature type, returns its sheet.
var texture_of: Callable
var _ghosts: Array[Ghost] = []
var _clock: float = 0.0
var _drawn: bool = false


func _process(delta: float) -> void:
	_clock += delta
	for k: int in range(_ghosts.size() - 1, -1, -1):
		_ghosts[k].age += delta
		if _ghosts[k].age >= TRAIL_SECONDS:
			_ghosts.remove_at(k)
	if player.state != null and player.state.is_charging():
		_leave_ghost()
	var shows: bool = not _ghosts.is_empty() or not barrel.bodies.is_empty()
	if shows or _drawn:
		queue_redraw()
	_drawn = shows


func _leave_ghost() -> void:
	if not _ghosts.is_empty() and _ghosts[-1].at.distance_to(player.position) < TRAIL_STEP:
		return
	var ghost := Ghost.new()
	ghost.at = player.position
	ghost.turn = player.rotation
	ghost.frame = sprite.frame
	_ghosts.append(ghost)


func _draw() -> void:
	for ghost: Ghost in _ghosts:
		_draw_ghost(ghost)
	for body: ScorpionFlung in barrel.bodies:
		var back: Vector2 = body.to.direction_to(body.from) * STREAK
		draw_line(body.at, body.at + back, Color(UiStyle.PAPER, 0.35), 6.0)
		ScorpionMarks.draw_body(self, texture_of.call(body.type), body, body.at, 1.1, _clock * SPIN)


func _draw_ghost(ghost: Ghost) -> void:
	var side := Vector2(
		sprite.texture.get_width() / float(sprite.hframes),
		sprite.texture.get_height() / float(sprite.vframes),
	)
	var cell := Vector2(ghost.frame % sprite.hframes, ghost.frame / sprite.hframes)
	draw_set_transform(ghost.at, ghost.turn)
	draw_texture_rect_region(
		sprite.texture,
		Rect2(-side * 0.5, side),
		Rect2(cell * side, side),
		Color(TRAIL, 0.5 * (1.0 - ghost.age / TRAIL_SECONDS)),
	)
	draw_set_transform(Vector2.ZERO)
