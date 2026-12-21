class_name EntryBackdrop
extends Node2D
## Behind the launch (Draft 50): deep space, stars streaking out from the
## vanishing point as the ship accelerates, and the target hulk (the cannon's
## picture of it, HulkPicture) growing ahead until it fills the view. The
## overdrive ("PREPARE FOR INSERTION") doubles the speed and turns the
## streaks hot. Drawn in code; the stars are seeded, so screenshots match.

const SPACE := Color("05060a")
const STAR_COOL := Color("c9d6ea")
const STAR_HOT := Color("ffb04a")
const STARS := 140
## Where the ship is heading: the hulk sits here and the stars fly from it.
const VANISH := Vector2(480, 230)
## Speed in depth units a second: flight start, flight end, overdrive end.
const SPEED := Vector3(0.6, 1.6, 4.0)
const NEAR := 0.03
## Hulk radius in px: flight start, flight end (overdrive end in HULK_FULL).
const HULK_FROM := 10.0
const HULK_TO := 170.0
const HULK_FULL := 760.0

var level: EntryLevel
## Depth travelled since the launch.
var travel: float = 0.0

var _angles := PackedFloat32Array()
var _depths := PackedFloat32Array()
var _colours: Array[Color] = []


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in STARS:
		_angles.append(rng.randf() * TAU)
		_depths.append(rng.randf())
	_colours = level.biome_colours()


func sync(delta: float) -> void:
	travel += delta * speed()
	queue_redraw()


## How fast the stars come at you now (depth units a second).
func speed() -> float:
	var seq: EntrySequence = level.sequence
	match seq.phase:
		EntrySequence.Phase.FLASH:
			return SPEED.x
		EntrySequence.Phase.FLIGHT:
			return lerpf(SPEED.x, SPEED.y, seq.progress() * seq.progress())
	return lerpf(SPEED.y, SPEED.z, seq.progress()) if seq.phase == EntrySequence.Phase.WARNING else SPEED.z


## The hulk's radius now: tiny at launch, filling the view by the rush.
func hulk_radius() -> float:
	var seq: EntrySequence = level.sequence
	match seq.phase:
		EntrySequence.Phase.FLASH:
			return HULK_FROM
		EntrySequence.Phase.FLIGHT:
			return HULK_FROM * pow(HULK_TO / HULK_FROM, seq.progress())
		EntrySequence.Phase.WARNING:
			return HULK_TO * pow(HULK_FULL / HULK_TO, seq.progress() * seq.progress())
	return HULK_FULL


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), SPACE)
	if level.sequence.phase >= EntrySequence.Phase.RUSH:
		return
	_draw_stars()
	HulkPicture.draw(self, level.hulk, VANISH, hulk_radius(), _colours)


func _draw_stars() -> void:
	var hot: float = 0.0
	if level.sequence.phase == EntrySequence.Phase.WARNING:
		hot = level.sequence.progress()
	var stretch: float = 0.02 + 0.03 * speed()
	for k: int in STARS:
		var depth: float = fposmod(_depths[k] - travel, 1.0) + NEAR
		var dir := Vector2.from_angle(_angles[k])
		var head: Vector2 = VANISH + dir * (16.0 / depth)
		var tail: Vector2 = VANISH + dir * (16.0 / (depth + stretch))
		var colour: Color = STAR_COOL.lerp(STAR_HOT, hot)
		colour.a = clampf(1.2 - depth, 0.2, 1.0)
		draw_line(tail, head, colour, 2.0 if depth < 0.25 else 1.0)
