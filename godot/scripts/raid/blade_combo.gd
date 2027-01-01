class_name BladeCombo
extends RefCounted
## The rhythm of a gun that is swung (the Tail blade), which is the Scorpion's own: one
## way, back the other, then a stab. For a moment each blow also cuts enemy bullets out
## of the air. Scene-free; GunRig does the hurting, BladeView the drawing.

const CUT_SECONDS := 0.12
## Left alone this long it starts again from the first cut.
const REST := 0.9

var gun: WeaponDef
var aim := Vector2.RIGHT
## Blows since it rested.
var count: int = 0
## The side the last cut came from: 1 or -1.
var side: float = -1.0
var stabbing: bool = false
## Seconds since the last blow.
var age: float = INF
var _cuts: int = 0


func swing(with: WeaponDef, along: Vector2) -> void:
	if age > REST:
		count = 0
	gun = with
	aim = along
	age = 0.0
	count += 1
	_cuts = gun.cuts_shots
	stabbing = gun.stab_every > 0 and count % gun.stab_every == 0
	if not stabbing:
		side = -side


func step(delta: float) -> void:
	age += delta


## Takes the bullets the blow meets out of the air while it still cuts. Returns where
## they were. Call each tick, before the bullets move.
func cut(shots: EnemyShotSim, origin: Vector2) -> PackedVector2Array:
	if age > CUT_SECONDS or _cuts <= 0 or shots.count == 0:
		return PackedVector2Array()
	var half: float = deg_to_rad(gun.arc_degrees) * 0.5
	var gone: PackedVector2Array = shots.cut_arc(origin, aim, gun.max_range, half, _cuts)
	_cuts -= gone.size()
	return gone


func clear() -> void:
	count = 0
	side = -1.0
	stabbing = false
	age = INF
	_cuts = 0
