class_name ScorpionView
extends Node2D
## Draws the Scorpion out of pieces that move on their own, so every attack has a pose
## of its own: the club swings back, the glands turn in and light up, the tail rears, the
## whole of it crouches. While it hunts the lights are down. Pieces blown off it lie where
## they fell. The sheet is 13 frames by 3 hunts (art bible art_raid_scorpion).

const SHEET := preload("res://assets/art/raid/scorpion.png")
const SIDE := 224.0
const SIZE := 1.15
const WALK := 6
const CLUB := 6
const GLAND := 7
const STUMPS := 8
const TAIL := 10
const TAIL_UP := 11
const TAIL_IN := 12
## Where the club and the glands join the body, facing right, before its size.
const JOINTS: Array[Vector2] = [Vector2(10.9, 16.6), Vector2(10.9, -16.6)]
## How far the club swings back, and through.
const CLUB_BACK := 1.5
const CLUB_THROUGH := -2.3
const GLAND_IN := 0.55
const TAIL_SLASH := 1.1
const STEPS := 0.055
const DARK := Color(0.008, 0.03, 0.05, 0.42)
const DARK_IN := 4.0
## Fainter than the swarm's: a fast gun keeps it lit, and its pieces must show.
const LIT := Color(1.4, 1.4, 1.4)
const WARNED := Color(1.7, 1.45, 1.75)
## What a piece looks like just before it comes off.
const WORN := Color(1.0, 0.45, 0.4)

var scorpion: Scorpion
var _clock: float = 0.0
var _legs: float = 0.0
var _dark: float = 0.0
var _was := Vector2.ZERO
var _art := Node2D.new()


func _ready() -> void:
	add_child(_art)
	_art.draw.connect(_draw_it)


func _process(delta: float) -> void:
	_clock += delta
	visible = scorpion.is_here() or _dark > 0.0 or not scorpion.lost.is_empty()
	if not visible:
		return
	_dark = move_toward(_dark, 1.0 if scorpion.is_hunting() else 0.0, delta * DARK_IN)
	var body: ScorpionBody = scorpion.body
	if body != null:
		_legs += body.at.distance_to(_was) * STEPS + delta
		_was = body.at
	_art.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if _dark > 0.0:
		var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
		draw_rect(view.grow(32.0), Color(DARK, DARK.a * _dark))


func _draw_it() -> void:
	for piece: Scorpion.Lost in scorpion.lost:
		_draw_lost(piece)
	var body: ScorpionBody = scorpion.body
	if body == null:
		return
	var at: Vector2 = body.at + _tremble(body)
	var squash: Vector2 = _crouch(body) * SIZE
	_put(int(_legs * 2.0) % WALK, body.tier, at, body.facing, squash, _tint(body, false))
	for k: int in JOINTS.size():
		_draw_piece(body, k, at, squash)
	_draw_tail(body, at, squash)


func _put(
	frame: int,
	hunt: int,
	at: Vector2,
	turn: float,
	scaled: Vector2,
	tint: Color,
	pivot := Vector2.ZERO,
) -> void:
	_art.draw_set_transform(at, turn, scaled)
	_art.draw_texture_rect_region(
		SHEET,
		Rect2(-Vector2(SIDE, SIDE) * 0.5 - pivot, Vector2(SIDE, SIDE)),
		Rect2(frame * SIDE, hunt * SIDE, SIDE, SIDE),
		tint,
	)


func _draw_piece(body: ScorpionBody, k: int, at: Vector2, squash: Vector2) -> void:
	var joint: Vector2 = JOINTS[k] * body.size()
	var place: Vector2 = at + (joint * squash).rotated(body.facing)
	if not body.has[k]:
		_put(STUMPS + k, body.tier, place, body.facing, squash, _tint(body, false), joint)
		return
	var turn: float = _club_turn(body) if k == ScorpionBody.Piece.CLUB else _gland_turn(body)
	var share: float = scorpion.def.piece_share / ScorpionBody.PARTS
	var most: float = scorpion.swarm.def_of(body.i).max_health * share if _known(body) else 1.0
	var tint: Color = _tint(body, _is_using(body, k)).lerp(
		WORN,
		minf(body.worn[k] / most, 1.0) * 0.8,
	)
	_put(CLUB + k, body.tier, place, body.facing + turn, squash, tint, joint)


## Drawn back through the warning, then thrown across.
func _club_turn(body: ScorpionBody) -> float:
	if body.attack == null or body.attack.kind != ScorpionAttack.Kind.SWEEP:
		return sin(_clock * 2.0) * 0.06
	match body.state:
		ScorpionBody.State.WIND:
			return CLUB_BACK * ease(body.wound(), 0.4)
		ScorpionBody.State.STRIKE:
			return lerpf(CLUB_BACK, CLUB_THROUGH, 1.0 - clampf(body.left / body.full, 0.0, 1.0))
	return CLUB_THROUGH * clampf(body.left / body.full, 0.0, 1.0)


## The glands turn in to face you and stay there while they fire.
func _gland_turn(body: ScorpionBody) -> float:
	if body.attack == null or body.attack.kind != ScorpionAttack.Kind.SPRAY:
		return sin(_clock * 2.3) * 0.06
	return GLAND_IN * (ease(body.wound(), 0.4) if body.state == ScorpionBody.State.WIND else 1.0)


func _draw_tail(body: ScorpionBody, at: Vector2, squash: Vector2) -> void:
	var frame: int = TAIL
	var turn: float = sin(_clock * 1.7) * 0.05
	var scaled: Vector2 = squash
	var attack: ScorpionAttack = body.attack
	if (
		attack != null
		and attack.kind
		in [ScorpionAttack.Kind.CUT, ScorpionAttack.Kind.STAB, ScorpionAttack.Kind.THROW]
	):
		if body.state == ScorpionBody.State.WIND:
			frame = TAIL_UP
			scaled *= 1.0 + 0.35 * ease(body.wound(), 0.4)
			turn = TAIL_SLASH * ease(body.wound(), 0.4) if attack.kind == ScorpionAttack.Kind.CUT else 0.0
		else:
			frame = TAIL_IN
			turn = _slash_turn(body) if attack.kind == ScorpionAttack.Kind.CUT else 0.0
	_put(frame, body.tier, at, body.facing + turn, scaled, _tint(body, frame == TAIL_UP))


func _slash_turn(body: ScorpionBody) -> float:
	if body.state != ScorpionBody.State.STRIKE:
		return -TAIL_SLASH
	return lerpf(TAIL_SLASH, -TAIL_SLASH, 1.0 - clampf(body.left / body.full, 0.0, 1.0))


func _is_using(body: ScorpionBody, k: int) -> bool:
	if body.attack == null or body.state != ScorpionBody.State.WIND:
		return false
	var kind: ScorpionAttack.Kind = body.attack.kind
	if k == ScorpionBody.Piece.CLUB:
		return kind == ScorpionAttack.Kind.SWEEP
	return kind == ScorpionAttack.Kind.SPRAY


## It sinks back on its legs before a ram.
func _crouch(body: ScorpionBody) -> Vector2:
	if body.attack == null or body.attack.kind != ScorpionAttack.Kind.RAM:
		return Vector2.ONE
	if body.state == ScorpionBody.State.WIND:
		return Vector2.ONE.lerp(Vector2(0.8, 1.12), ease(body.wound(), 0.4))
	return Vector2(1.14, 0.92) if body.state == ScorpionBody.State.STRIKE else Vector2.ONE


func _tremble(body: ScorpionBody) -> Vector2:
	match body.state:
		ScorpionBody.State.SHRIEK:
			return Vector2(sin(_clock * 70.0) * 4.0, 0.0)
		ScorpionBody.State.WIND:
			return Vector2(sin(_clock * 60.0) * 1.2 * body.wound(), 0.0)
	return Vector2.ZERO


func _known(body: ScorpionBody) -> bool:
	return body.i >= 0 and body.i < scorpion.swarm.count


## The piece about to be used glows; all of it flashes when hit.
func _tint(body: ScorpionBody, using: bool) -> Color:
	if using:
		return Color.WHITE.lerp(WARNED, 0.5 + 0.5 * sin(_clock * 22.0))
	return LIT if _known(body) and scorpion.swarm.flash[body.i] > 0.0 else Color.WHITE


func _draw_lost(piece: Scorpion.Lost) -> void:
	var along: float = ease(piece.gone / Scorpion.PIECE_SECONDS, 0.4)
	var joint: Vector2 = JOINTS[piece.piece] * ScorpionBody.SIZES[piece.hunt]
	var tint: Color = Color.WHITE.lerp(Color(0.62, 0.55, 0.6), along)
	var at: Vector2 = piece.from.lerp(piece.to, along)
	_put(
		CLUB + piece.piece,
		piece.hunt,
		at,
		piece.facing + along * 4.0,
		Vector2.ONE * SIZE * (1.0 + 0.3 * sin(PI * along)),
		tint,
		joint * 2.0,
	)
