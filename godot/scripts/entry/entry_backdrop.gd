class_name EntryBackdrop
extends Node2D
## Behind the entry: deep space with two layers of scrolling stars in the
## field, stretched into fast streaks across the whole screen during the
## flight after the launch flash (DESIGN §2: an extremely fast background).
## Drawn in code; the stars are fixed (seeded), so screenshots match.

const SPACE := Color("05060a")
const STAR_NEAR := Color("c9d6ea")
const STAR_FAR := Color("6f7f9a")
const STARS := 90
const NEAR_SPEED := 90.0
const FAR_SPEED := 35.0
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
	var fast: bool = level.sequence.phase <= EntrySequence.Phase.FLIGHT
	scroll += delta * (FLIGHT_SPEED if fast else 1.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), SPACE)
	if level.sequence.phase <= EntrySequence.Phase.FLIGHT:
		_draw_streaks()
	else:
		_draw_stars()


func _draw_streaks() -> void:
	for k: int in _stars.size():
		var star: Vector2 = _stars[k]
		var y: float = fposmod(star.y + scroll * (0.5 + float(k % 3) * 0.25), 540.0 + STREAK)
		var colour: Color = STAR_NEAR if k % 2 == 0 else STAR_FAR
		draw_rect(Rect2(star.x, y - STREAK, 1, STREAK), colour)


func _draw_stars() -> void:
	var origin: Vector2 = level.field_origin
	var width: float = level.def.field_width
	for k: int in _stars.size():
		var near: bool = k % 2 == 0
		var star: Vector2 = _stars[k]
		var x: float = origin.x + fposmod(star.x, width)
		var y: float = fposmod(star.y + scroll * (NEAR_SPEED if near else FAR_SPEED), 540.0)
		var size: Vector2 = Vector2(1, 3) if near else Vector2(1, 2)
		draw_rect(Rect2(Vector2(x, y), size), STAR_NEAR if near else STAR_FAR)
