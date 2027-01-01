class_name ScorpionView
extends Node2D
## Draws the Scorpion out of pieces that move on their own, so every attack has a pose
## of its own: the club is hauled back, the glands swell, the tail rears for a stab or cocks
## to one side for a cut, the legs bunch for a ram. Nothing is drawn on the floor: the pose
## is the warning, and just before the blow it goes dead still and the weapon glints. Open, it
## is staggered: legs buckled flat, everything hanging, reeling on the spot. While it hunts
## the lights are down. Pieces blown off it lie where they fell. The sheet is 20 frames by 3 hunts (art bible art_raid_scorpion).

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
const CLUB_BACK := 13
const CLUB_OUT := 14
const GLAND_FULL := 15
const TAIL_COCKED := 16
const BRACED := 17
const DOWN := 18
const TAIL_LIMP := 19
## Where the weapons reach on the sheet at SIZE, before the size of the hunt.
const OUT := 112.0
## Where the club and the glands join the body, facing right, before its size.
const JOINTS: Array[Vector2] = [Vector2(10.9, 16.6), Vector2(10.9, -16.6)]
## How far back it leans before each attack, how far into it, and how far it twists, in
## the order of ScorpionAttack.Kind.
const LEANS: Array[float] = [8.0, 6.0, 14.0, 6.0, 10.0, 20.0]
const LUNGES: Array[float] = [10.0, 12.0, 14.0, -10.0, 8.0, 0.0]
const TWISTS: Array[float] = [0.4, 0.35, 0.0, 0.0, 0.0, 0.0]
## The reared tail comes up towards you.
const REARED := 1.5
## Its legs scrabble for grip this fast before a ram.
const SCRABBLE := 15.0
## Staggered: how far it reels to each side, how fast, and how far its weapons hang back.
const REEL := 0.13
const REEL_SPEED := 5.0
const DROOP := 0.75
## Pictures left behind a fast blow.
const GHOSTS := 3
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
	for flung: ScorpionFlung in scorpion.flung:
		_draw_shadow(flung)
	var body: ScorpionBody = scorpion.body
	if body == null:
		return
	var at: Vector2 = body.at + _lean(body) + _tremble(body)
	if _is_doing(body, ScorpionAttack.Kind.RAM) and body.state == ScorpionBody.State.STRIKE:
		for k: int in range(GHOSTS, 0, -1):
			var behind: Vector2 = at - body.attack.way * 20.0 * k
			_put(BRACED, body.tier, behind, body.facing, _crouch(body) * SIZE, _ghost(k))
	_draw_body(body, at)


func _draw_body(body: ScorpionBody, at: Vector2) -> void:
	var squash: Vector2 = _crouch(body) * SIZE
	var winding: bool = body.state == ScorpionBody.State.WIND
	var frame: int = int(_legs * 2.0) % WALK
	if winding and _is_doing(body, ScorpionAttack.Kind.RAM):
		if body.locked or fmod(_clock * SCRABBLE, 2.0) < 1.0:
			frame = BRACED
		else:
			frame = int(_clock * SCRABBLE) % WALK
	elif body.is_open:
		frame = DOWN
	_put(frame, body.tier, at, body.facing + _twist(body), squash, _tint(body, false))
	_draw_club(body, at, squash)
	_draw_gland(body, at, squash)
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


static func _ghost(k: int) -> Color:
	return Color(1.0, 0.8, 0.85, 0.42 - 0.11 * k)


func _is_doing(body: ScorpionBody, kind: ScorpionAttack.Kind) -> bool:
	return body.attack != null and body.attack.kind == kind


## Quick into the pose, then held: what it is about to do shows early.
func _pull(body: ScorpionBody) -> float:
	return ease(body.wound(), ScorpionBody.WINDS)


## 0 to 1 through a blow, most of it in the first moment.
func _through(body: ScorpionBody) -> float:
	return ease(1.0 - clampf(body.left / body.full, 0.0, 1.0), 0.35)


## Away from you before a blow, into it as it lands, and straining at a stuck blade.
func _lean(body: ScorpionBody) -> Vector2:
	if body.attack == null:
		return Vector2.ZERO
	var kind: ScorpionAttack.Kind = body.attack.kind
	var ahead := Vector2.from_angle(body.facing)
	match body.state:
		ScorpionBody.State.WIND:
			return -ahead * LEANS[kind] * _pull(body)
		ScorpionBody.State.STRIKE:
			return ahead * LUNGES[kind]
		ScorpionBody.State.STUCK:
			if body.is_open:
				return _reel(ahead)
			return ahead * LUNGES[kind] * clampf(body.left / body.full, 0.0, 1.0)
	return Vector2.ZERO


## Staggered, it rolls from side to side and sags back.
func _reel(ahead: Vector2) -> Vector2:
	var side: float = sin(_clock * REEL_SPEED * 0.5) * 6.0
	return ahead.orthogonal() * side - ahead * 4.0 * absf(sin(_clock * REEL_SPEED))


func _twist(body: ScorpionBody) -> float:
	if body.is_open:
		return sin(_clock * REEL_SPEED) * REEL
	if body.attack == null:
		return 0.0
	var most: float = TWISTS[body.attack.kind]
	if body.attack.kind == ScorpionAttack.Kind.CUT:
		most *= body.swing
	match body.state:
		ScorpionBody.State.WIND:
			return most * _pull(body)
		ScorpionBody.State.STRIKE:
			return lerpf(most, -most, _through(body))
		ScorpionBody.State.STUCK:
			return -most * clampf(body.left / body.full, 0.0, 1.0)
	return 0.0


## A piece at rest on its joint, or the stump it left.
func _draw_rest(body: ScorpionBody, k: int, turn: float, at: Vector2, squash: Vector2) -> void:
	var joint: Vector2 = JOINTS[k] * body.size()
	var facing: float = body.facing + _twist(body)
	var place: Vector2 = at + (joint * squash).rotated(facing)
	var frame: int = CLUB + k if body.has[k] else STUMPS + k
	var tint: Color = _wear(body, k, false) if body.has[k] else _tint(body, false)
	_put(frame, body.tier, place, facing + turn, squash, tint, joint)


## Hauled right back behind it, then thrown across at full stretch.
func _draw_club(body: ScorpionBody, at: Vector2, squash: Vector2) -> void:
	var k: int = ScorpionBody.Piece.CLUB
	if body.is_open:
		_draw_rest(body, k, DROOP, at, squash)
		return
	if not body.has[k] or not _is_doing(body, ScorpionAttack.Kind.SWEEP):
		_draw_rest(body, k, sin(_clock * 2.0) * 0.06, at, squash)
		return
	var tint: Color = _wear(body, k, true)
	match body.state:
		ScorpionBody.State.WIND:
			if body.wound() < 0.15:
				_draw_rest(body, k, body.wound() * 6.0, at, squash)
				return
			var up: Vector2 = squash * (0.95 + 0.2 * _pull(body))
			var turn: float = body.facing + _twist(body) + lerpf(-0.5, 0.1, _pull(body))
			_put(CLUB_BACK, body.tier, at, turn, up, tint)
		ScorpionBody.State.STRIKE:
			_swing(body, CLUB_OUT, at, squash, body.attack.half, tint)
		_:
			var left: float = clampf(body.left / body.full, 0.0, 1.0)
			_draw_rest(body, k, -1.6 * left, at, squash)


## A weapon at full stretch from `from` to the other side, with its blur behind it.
func _swing(
	body: ScorpionBody,
	frame: int,
	at: Vector2,
	scaled: Vector2,
	from: float,
	tint: Color,
) -> void:
	var gone: float = _through(body)
	for k: int in range(GHOSTS, -1, -1):
		var turn: float = lerpf(from, -from, maxf(gone - 0.13 * k, 0.0))
		_put(frame, body.tier, at, body.facing + turn, scaled, tint if k == 0 else _ghost(k))


## The glands swell and throb, then spit and go slack.
func _draw_gland(body: ScorpionBody, at: Vector2, squash: Vector2) -> void:
	var k: int = ScorpionBody.Piece.GLAND
	if body.is_open:
		_draw_rest(body, k, -DROOP, at, squash * 0.9)
		return
	var spraying: bool = _is_doing(body, ScorpionAttack.Kind.SPRAY)
	if not body.has[k] or not spraying or body.state != ScorpionBody.State.WIND:
		var spent: bool = spraying and body.state == ScorpionBody.State.STRIKE
		_draw_rest(body, k, sin(_clock * 2.3) * 0.06, at, squash * (0.8 if spent else 1.0))
		return
	var joint: Vector2 = JOINTS[k] * body.size()
	var throb: float = 0.0 if body.locked else 0.09 * sin(_clock * (16.0 + 22.0 * body.wound()))
	var swollen: Vector2 = squash * (lerpf(0.7, 1.2, _pull(body)) + throb)
	var place: Vector2 = at + (joint * squash).rotated(body.facing)
	_put(GLAND_FULL, body.tier, place, body.facing, swollen, _wear(body, k, true), joint)


## Reared high and straight behind it for a stab or a throw, cocked out to one side for
## a cut. In a blow it stretches just as far as it hurts.
func _draw_tail(body: ScorpionBody, at: Vector2, squash: Vector2) -> void:
	var cuts: bool = _is_doing(body, ScorpionAttack.Kind.CUT)
	var stabs: bool = _is_doing(body, ScorpionAttack.Kind.STAB)
	var using: bool = cuts or stabs or _is_doing(body, ScorpionAttack.Kind.THROW)
	if body.is_open and not stabs:
		_put(TAIL_LIMP, body.tier, at, body.facing + _twist(body) * 2.0, squash, _tint(body, false))
		return
	if not using:
		var idle: float = body.facing + _twist(body) + sin(_clock * 1.7) * 0.05
		_put(TAIL, body.tier, at, idle, squash, _tint(body, false))
		return
	var side := Vector2(1.0, body.swing if cuts else 1.0)
	var pulled: float = _pull(body)
	if body.state == ScorpionBody.State.WIND:
		var frame: int = TAIL_COCKED if cuts else TAIL_UP
		var up: float = lerpf(0.9, 1.15 if cuts else REARED, pulled)
		var turn: float = lerpf(-0.6, 0.1, pulled) * body.swing if cuts else 0.0
		_put(frame, body.tier, at, body.facing + turn, squash * side * up, _tint(body, true))
		return
	if not cuts and not stabs:
		_put(TAIL_IN, body.tier, at, body.facing, squash, _tint(body, false))
		return
	side.x = clampf(body.attack.reach / (OUT * body.size()), 0.6, 1.3)
	var half: float = body.attack.half * body.swing if cuts else 0.0
	if body.state == ScorpionBody.State.STRIKE and cuts:
		_swing(body, TAIL_IN, at, squash * side, half, _tint(body, false))
		return
	_put(TAIL_IN, body.tier, at, body.facing - half, squash * side, _tint(body, false))


## It bunches back on its legs before a ram, and stretches out in it.
func _crouch(body: ScorpionBody) -> Vector2:
	if not _is_doing(body, ScorpionAttack.Kind.RAM):
		return Vector2.ONE
	if body.state == ScorpionBody.State.WIND:
		return Vector2.ONE.lerp(Vector2(0.78, 1.1), _pull(body))
	return Vector2(1.16, 0.9) if body.state == ScorpionBody.State.STRIKE else Vector2.ONE


## It shakes with effort as it winds up, and stops dead once it has picked its line.
func _tremble(body: ScorpionBody) -> Vector2:
	match body.state:
		ScorpionBody.State.SHRIEK:
			return Vector2(sin(_clock * 70.0) * 4.0, 0.0)
		ScorpionBody.State.WIND:
			if not body.locked:
				return Vector2(sin(_clock * 60.0), cos(_clock * 47.0)) * 2.2 * body.wound()
	return Vector2.ZERO


## Just under a thrown one, so you can see where it is coming down.
func _draw_shadow(flung: ScorpionFlung) -> void:
	if flung.is_lob():
		_art.draw_set_transform(flung.at, 0.0, Vector2(1.0, 0.6))
		_art.draw_circle(Vector2.ZERO, 20.0 - 6.0 * flung.height(), Color(0, 0, 0, 0.55))


func _known(body: ScorpionBody) -> bool:
	return body.i >= 0 and body.i < scorpion.swarm.count


## The weapon about to be used glows; all of it flashes when hit.
func _tint(body: ScorpionBody, using: bool) -> Color:
	if using and body.state == ScorpionBody.State.WIND:
		if body.locked:
			return WARNED
		return Color.WHITE.lerp(WARNED, 0.4 + 0.4 * sin(_clock * 22.0))
	return LIT if _known(body) and scorpion.swarm.flash[body.i] > 0.0 else Color.WHITE


## A piece reddens the nearer it is to coming off.
func _wear(body: ScorpionBody, k: int, using: bool) -> Color:
	var tint: Color = _tint(body, using)
	if not _known(body):
		return tint
	var most: float = scorpion.swarm.def_of(body.i).max_health
	var full: float = ScorpionBody.part_of(scorpion.def, most, body.tier) * scorpion.def.piece_share
	return tint.lerp(WORN, minf(body.worn[k] / full, 1.0) * 0.8)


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
