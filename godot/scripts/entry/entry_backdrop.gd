class_name EntryBackdrop
extends Node2D
## Behind the entry: deep space with stars stretched into fast streaks
## (DESIGN §2: an extremely fast background). During the flight after the
## launch flash they fill the whole screen; from the shmup on they stay in
## the field at the same speed (owner playtest, Draft 35: the shmup's stars
## are as fast as the flight's). Each star moves at half to all of
## FLIGHT_SPEED, so the layers still read as depth.
## Drawn in code; the stars are fixed (seeded), so screenshots match.

const SPACE := Color("05060a")
const STAR_NEAR := Color("c9d6ea")
const STAR_FAR := Color("6f7f9a")
const STARS := 90
const FLIGHT_SPEED := 2600.0
const STREAK := 46.0

var level: EntryLevel
var scroll: float = 0.0

var _stars := PackedVector2Array()


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in STARS:
		_stars.append(Vector2(rng.randf_range(0.0, 960.0), rng.randf_range(0.0, 540.0)))


func sync(delta: float) -> void:
	scroll += delta * FLIGHT_SPEED
	queue_redraw()


## How fast the fastest stars move now, in px a second (tests).
func speed() -> float:
	return FLIGHT_SPEED


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), SPACE)
	var whole_screen: bool = level.sequence.phase <= EntrySequence.Phase.FLIGHT
	var left: float = 0.0 if whole_screen else level.field_origin.x
	var width: float = 960.0 if whole_screen else level.def.field_width
	for k: int in _stars.size():
		var star: Vector2 = _stars[k]
		var x: float = left + fposmod(star.x, width)
		var y: float = fposmod(star.y + scroll * (0.5 + float(k % 3) * 0.25), 540.0 + STREAK)
		var colour: Color = STAR_NEAR if k % 2 == 0 else STAR_FAR
		draw_rect(Rect2(x, y - STREAK, 1, STREAK), colour)
