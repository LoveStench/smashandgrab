class_name ScorpionMarks
extends Node2D
## What you must read over the top of everything while the Scorpion hunts you: the glint
## on its weapon as it stops following you, the bodies in the air, and the ring while it
## is open. Nothing marks the ground. Code-drawn (art bible fx_scorpion_marks).

## Where each weapon ends when it is drawn back, facing right, in the order of
## ScorpionAttack.Kind, before the size of the hunt.
const TIPS: Array[Vector2] = [
	Vector2(-34, 74),
	Vector2(26, 116),
	Vector2(-30, 0),
	Vector2(56, -32),
	Vector2(-30, 0),
	Vector2(20, 0),
]
const GLINT_SECONDS := 0.16
const GLINT := 30.0
## The bodies a creature sheet holds side by side, and the frames down it.
const LOOKS := 3
const FRAMES := 4
const SPIN := 16.0
const RING := 52.0
const TRAIL := 26.0

var scorpion: Scorpion
## Takes a creature type, returns its sheet.
var texture_of: Callable
var _clock: float = 0.0
var _drawn: bool = false


func _process(delta: float) -> void:
	_clock += delta
	var shows: bool = scorpion.body != null or not scorpion.flung.is_empty()
	if shows or _drawn:
		queue_redraw()
	_drawn = shows


func _draw() -> void:
	var body: ScorpionBody = scorpion.body
	if body != null:
		if body.state == ScorpionBody.State.WIND and body.locked:
			_draw_glint(body)
		if body.is_open:
			var beat: float = 0.5 + 0.5 * sin(_clock * 14.0)
			draw_arc(body.at, RING * body.size(), 0.0, TAU, 48, Color(UiStyle.BRAND, beat), 4.0)
		if body.held != null:
			_draw_held(body)
	for flung: ScorpionFlung in scorpion.flung:
		_draw_flung(flung)


static func tip_of(body: ScorpionBody) -> Vector2:
	var tip: Vector2 = TIPS[body.attack.kind] * body.size()
	if body.attack.kind == ScorpionAttack.Kind.CUT:
		tip.y *= body.swing
	return body.at + tip.rotated(body.facing)


## A star that flares and is gone: from here on it cannot turn.
func _draw_glint(body: ScorpionBody) -> void:
	var gone: float = (ScorpionBody.LOCK - body.left) / GLINT_SECONDS
	if gone > 1.0:
		return
	var at: Vector2 = tip_of(body)
	var far: float = GLINT * sin(PI * clampf(gone, 0.0, 1.0))
	var points := PackedVector2Array()
	for k: int in 8:
		points.append(at + Vector2.from_angle(TAU * k / 8.0) * (far if k % 2 == 0 else far * 0.16))
	if far > 1.0:
		draw_colored_polygon(points, Color.WHITE)


## Snatched off the floor and held up on the end of its tail, struggling.
func _draw_held(body: ScorpionBody) -> void:
	var up: float = clampf(body.wound() * 4.0, 0.0, 1.0)
	var at: Vector2 = body.held.from.lerp(tip_of(body), up)
	_draw_body(body.held, at, 1.0 + 0.4 * up, sin(_clock * 24.0) * 0.5)


## Never mistaken for one of the swarm running at you: ringed in magenta, spinning,
## with a tail behind it. A thrown one has its shadow under it (ScorpionView).
func _draw_flung(flung: ScorpionFlung) -> void:
	var turn: float = _clock * SPIN
	var lift := Vector2(0, -44.0 * flung.height())
	var back: Vector2 = flung.to.direction_to(flung.from) * TRAIL
	var at: Vector2 = flung.at + lift
	draw_line(at, at + back, Color(RaidPalette.ENEMY_FIRE, 0.5), 7.0)
	draw_arc(at, 15.0, 0.0, TAU, 20, RaidPalette.ENEMY_FIRE, 2.0)
	_draw_body(flung, at, 1.0 + 0.5 * flung.height(), turn)


func _draw_body(flung: ScorpionFlung, at: Vector2, scaled: float, turn: float) -> void:
	var sheet: Texture2D = texture_of.call(flung.type)
	var side := Vector2(sheet.get_width() / float(LOOKS), sheet.get_height() / float(FRAMES))
	draw_set_transform(at, turn, Vector2(scaled, scaled))
	draw_texture_rect_region(
		sheet,
		Rect2(-side * 0.5, side),
		Rect2(Vector2((flung.look % LOOKS) * side.x, 0), side),
	)
	draw_set_transform(Vector2.ZERO)
