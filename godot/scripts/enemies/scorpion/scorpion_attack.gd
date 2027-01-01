class_name ScorpionAttack
extends RefCounted
## One attack of the Scorpion: what it is, and the ground it covers. The warning on
## the floor is drawn from this same shape and the hit is tested against it, so what
## you see is always what you get.

enum Kind {
	SWEEP, ## The club: a wide arc that throws you.
	CUT, ## The tail blades: a short arc, several in a row once it is nearly dead.
	STAB, ## The tail over its back: a long thin line, and the blade sticks.
	SPRAY, ## The glands: a fan of shots.
	THROW, ## One of the swarm, lobbed at where you will be.
	RAM, ## Straight down a lane, through everything.
}

var kind: Kind = Kind.SWEEP
var from := Vector2.ZERO
var way := Vector2.RIGHT
var reach: float = 0.0
## Arcs: half their angle. Lines: half their width.
var half: float = 0.0
## A throw: where it comes down; `reach` is its radius there.
var spot := Vector2.ZERO


func is_arc() -> bool:
	return kind == Kind.SWEEP or kind == Kind.CUT or kind == Kind.SPRAY


func is_line() -> bool:
	return kind == Kind.STAB or kind == Kind.RAM


## Whether it covers a body of `radius` at `at`.
func touches(at: Vector2, radius: float) -> bool:
	if kind == Kind.THROW:
		return at.distance_to(spot) <= reach + radius
	var off: Vector2 = at - from
	if is_line():
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, from, from + way * reach)
		return at.distance_to(near) <= half + radius
	if off.length() > reach + radius:
		return false
	return off.length() < radius or absf(way.angle_to(off)) <= half + radius / off.length()


## The outline of it, for the warning. `full` (0 to 1) is how far it has filled.
func outline(full: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	if kind == Kind.THROW:
		for k: int in 33:
			points.append(spot + Vector2.from_angle(TAU * k / 32.0) * reach * full)
	elif is_line():
		var side: Vector2 = way.orthogonal() * half
		var tip: Vector2 = from + way * reach * full
		points.append_array([from + side, tip + side, tip - side, from - side, from + side])
	else:
		points.append(from)
		for k: int in 25:
			var turn: float = lerpf(-half, half, k / 24.0)
			points.append(from + way.rotated(turn) * reach * full)
		points.append(from)
	return points
