class_name EntryBackdrop
extends Node2D
## Behind the launch (Drafts 50 and 83): the sky and the rift, stars streaking
## out from the vanishing point as the ship accelerates, wreckage flying past,
## and the target hulk just as the cannon showed it, growing until the section
## the ship hits fills the view (its hull is EntryHull's). The overdrive ("PREPARE FOR INSERTION")
## doubles the speed and turns the streaks hot. Seeded, so screenshots match.

const STAR_COOL := Color("c9d6ea")
const STAR_HOT := Color("ffb04a")
const STARS := 140
## Where the ship is heading: the hulk sits here and the stars fly from it. The
## view starts level, as in the cannon, and tips to make room for the ship.
const VANISH_FROM := Vector2(480, 270)
const VANISH := Vector2(480, 230)
const TIP_SHARE := 0.3
## Speed in depth units a second: flight start, flight end, overdrive end.
const SPEED := Vector3(0.6, 1.4, 5.5)
const NEAR := 0.03
## The hulk's size as the afterburners catch, and as the ship hits it. It starts
## at the size the cannon showed (HulkDef.seen_zoom). It grows by one curve all the way (Draft 90), always faster, and much
## faster once they burn (Draft 91), so nothing stalls or jumps.
const HULK_CRUISE := 2.1
const HULK_TO := 22.0
## How much nearer the rift comes on the way.
const RIFT_NEARER := 0.8
## The hulk's light and swarm are drawn until it is this close.
const INSIDE_UNTIL := 2.0
const JUNK := 9
const JUNK_REACH := Vector2(26, 20)
const JUNK_FAR := 0.7
## The streaks and the wreckage come up out of the cannon's still view.
const COME_UP_SECONDS := 0.3

var level: EntryLevel
## Depth travelled since the launch.
var travel: float = 0.0

var _angles := PackedFloat32Array()
var _depths := PackedFloat32Array()
## Wreckage on the way: angle, depth and turn of each piece.
var _junk := PackedVector3Array()
var _time: float = 0.0


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	_time = level.hulk.seen_time
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in STARS:
		_angles.append(rng.randf() * TAU)
		_depths.append(rng.randf())
	for k: int in JUNK:
		_junk.append(Vector3(rng.randf() * TAU, (k + rng.randf()) / JUNK, rng.randf() * TAU))


func sync(delta: float) -> void:
	travel += delta * speed()
	_time += delta
	queue_redraw()


## How fast the stars come at you now (depth units a second).
func speed() -> float:
	var seq: EntrySequence = level.sequence
	match seq.phase:
		EntrySequence.Phase.CLEAR:
			return SPEED.x
		EntrySequence.Phase.FLIGHT:
			return lerpf(SPEED.x, SPEED.y, seq.progress() * seq.progress())
	return lerpf(SPEED.y, SPEED.z, seq.progress()) if seq.phase == EntrySequence.Phase.WARNING else SPEED.z


## The hulk's size now: the cannon's at launch, far past the view at the hit.
func hulk_scale() -> float:
	var caught: float = level.sequence.cruise_share()
	var gone: float = level.sequence.approach() / caught
	var first: float = level.hulk.seen_zoom
	var cruise: float = log(HULK_CRUISE / first)
	if gone <= 1.0:
		return first * exp(cruise * gone * gone)
	# On at the speed it had, and the burn on top of that.
	var coast: float = 2.0 * cruise * (1.0 / caught - 1.0)
	var burn: float = log(HULK_TO / HULK_CRUISE) - coast
	var share: float = level.sequence.boost()
	return HULK_CRUISE * exp(coast * share + burn * share * share)


func vanish() -> Vector2:
	match level.sequence.phase:
		EntrySequence.Phase.CLEAR:
			return VANISH_FROM
		EntrySequence.Phase.FLIGHT:
			return VANISH_FROM.lerp(VANISH, smoothstep(0.0, TIP_SHARE, level.sequence.progress()))
		EntrySequence.Phase.RUSH:
			var late: float = level.sequence.progress() * level.sequence.progress()
			return VANISH.lerp(EntryOverlay.IMPACT_AT, late)
	return VANISH


## The middle of the hulk: the flight steers from there to where it will hit.
func hulk_at() -> Vector2:
	var steered: float = 1.0
	match level.sequence.phase:
		EntrySequence.Phase.CLEAR:
			steered = 0.0
		EntrySequence.Phase.FLIGHT:
			steered = smoothstep(0.0, 1.0, level.sequence.progress())
	return vanish() - level.picture.look.hit(level.landing()) * hulk_scale() * steered


## How much of the streaks and the wreckage shows, 0 to 1.
func come_up() -> float:
	return smoothstep(0.0, COME_UP_SECONDS, level.sequence.elapsed)


func _draw() -> void:
	if level.sequence.phase >= EntrySequence.Phase.IMPACT:
		return
	SpacePicture.draw_sky(self, level.hulk.seen_at)
	_draw_stars()
	_draw_rift()
	level.picture.draw(self, hulk_at(), hulk_scale(), _time, hulk_scale() < INSIDE_UNTIL)
	_draw_junk()


func _draw_rift() -> void:
	var nearer: float = 1.0 + RIFT_NEARER * pow(level.sequence.approach(), 2.0)
	var near: float = level.hulk.seen_zoom * nearer
	var from: Vector2 = SpacePicture.rift_from(level.hulk.seen_at) * near
	SpacePicture.draw_rift(self, vanish() + from, near, _time)


func _draw_junk() -> void:
	for k: int in _junk.size():
		var depth: float = fposmod(_junk[k].y - travel * 0.8, 1.0) + NEAR
		if depth > JUNK_FAR:
			continue
		var at: Vector2 = vanish() + Vector2.from_angle(_junk[k].x) * JUNK_REACH / depth
		SpacePicture.draw_chunk(self, k, at, 6.4 / depth, _junk[k].z + _time * 2.0, come_up())
	draw_set_transform(Vector2.ZERO)


func _draw_stars() -> void:
	var hot: float = 0.0
	if level.sequence.phase == EntrySequence.Phase.WARNING:
		hot = level.sequence.progress()
	elif level.sequence.phase == EntrySequence.Phase.RUSH:
		hot = 1.0
	var stretch: float = 0.02 + 0.03 * speed()
	for k: int in STARS:
		var depth: float = fposmod(_depths[k] - travel, 1.0) + NEAR
		var dir := Vector2.from_angle(_angles[k])
		var head: Vector2 = vanish() + dir * (16.0 / depth)
		var tail: Vector2 = vanish() + dir * (16.0 / (depth + stretch))
		var colour: Color = STAR_COOL.lerp(STAR_HOT, hot)
		colour.a = clampf(1.2 - depth, 0.2, 1.0) * come_up()
		draw_line(tail, head, colour, 2.0 if depth < 0.25 else 1.0)
