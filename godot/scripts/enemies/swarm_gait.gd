class_name SwarmGait
extends RefCounted
## What makes the swarm move like animals and not like a formation (DESIGN §4,
## Draft 66, "Alive" in docs/plans/the-horde.html). Every body has its own
## speed and size, speeds up and slows down, wanders off its line, swings round
## the player or cuts them off, crouches and pounces when close, and flinches
## when its neighbour dies. Small creatures do all of it; big ones only sway.
## It only bends the shared flow field's heading: no paths or queries of its own.
## SwarmSim owns one if the raid asks for it and keeps its indices in step.
## Perf: far bodies work out their wandering every FAR_EVERY ticks and keep it
## in between; times are absolute, so nothing is counted down per body.

const SMALL_RADIUS := 12.0
const STEADY: Array[String] = ["lasso", "howl", "nest", "stalk", "shoal", "stalker"]
const FAR_EVERY := 6
const NEAR := 110.0
## Speeds up and slows down by this share.
const SURGE := 0.22
## The most a body turns off the field's heading (radians), and the share of
## it that is left beside a wall.
const MOST_TURN := 1.0
const BY_WALL := 0.3
const FLANK := 150.0
const MOST_LEAD := 0.7
const POUNCE_FROM := 85.0
const POUNCE_LEAST := 26.0
const CROUCH_SECONDS := 0.18
const LEAP_SECONDS := 0.24
const CROUCH_SPEED := 0.12
const LEAP_SPEED := 2.3
const POUNCE_REST := Vector2(1.3, 2.5)
## A rushing body commits this close to the player, and runs on this long.
const COMMIT_FROM := 150.0
const COMMIT_SECONDS := 0.9
const FLINCH_REACH := 44.0
const FLINCH_KNOCK := 70.0
const DAZE_SECONDS := 0.22
const DAZE_SPEED := 0.25
const WADDLE_RATE := 11.0
const WADDLE := 0.16

## Speed now, as a multiple of the creature's own (SwarmSim reads it).
var pace := PackedFloat32Array()
## Drawn this much bigger or smaller.
var size := PackedFloat32Array()
var seconds: float = 0.0

var _target := Vector2.INF
var _target_speed := Vector2.ZERO
var _tick: int = 0
var _small := PackedByteArray()
var _steady := PackedByteArray()
var _phase := PackedFloat32Array()
var _beat := PackedFloat32Array()
var _sway := PackedFloat32Array()
var _own := PackedFloat32Array()
var _flank := PackedFloat32Array()
var _lead := PackedFloat32Array()
var _turn := PackedFloat32Array()
var _pounce_at := PackedFloat32Array()
var _next_pounce := PackedFloat32Array()
var _dazed_until := PackedFloat32Array()
## Above 1 while it rushes in with a wave, until it has run past the player.
var _rush := PackedFloat32Array()
var _commit_until := PackedFloat32Array()
var _commit := PackedVector2Array()
## 1 for the bodies of the wave being fought.
var _enlisted := PackedByteArray()
var _rng := RandomNumberGenerator.new()


func _init(capacity: int, rng_seed: int) -> void:
	_rng.seed = rng_seed
	pace.resize(capacity)
	size.resize(capacity)
	_phase.resize(capacity)
	_beat.resize(capacity)
	_sway.resize(capacity)
	_own.resize(capacity)
	_flank.resize(capacity)
	_lead.resize(capacity)
	_turn.resize(capacity)
	_pounce_at.resize(capacity)
	_next_pounce.resize(capacity)
	_dazed_until.resize(capacity)
	_rush.resize(capacity)
	_commit_until.resize(capacity)
	_small.resize(capacity)
	_steady.resize(capacity)
	_enlisted.resize(capacity)
	_commit.resize(capacity)


## Small creatures that hunt in crowds: swarmers, drifters and their elites.
static func is_small(def: EnemyDef) -> bool:
	return def.behaviour == "chase" and def.radius < SMALL_RADIUS


## Gives a newly spawned enemy its own way of moving.
func reset(i: int, def: EnemyDef) -> void:
	var small: bool = is_small(def)
	_small[i] = 1 if small else 0
	_steady[i] = 1 if STEADY.has(def.behaviour) else 0
	_phase[i] = _rng.randf() * TAU
	_beat[i] = _rng.randf_range(0.7, 1.8)
	_sway[i] = _rng.randf_range(0.35, 0.8) if small else 0.15
	_own[i] = _rng.randf_range(0.8, 1.22) if small else _rng.randf_range(0.92, 1.08)
	size[i] = _rng.randf_range(0.84, 1.2) if small else _rng.randf_range(0.94, 1.08)
	_flank[i] = (_rng.randf() + _rng.randf() - 1.0) * FLANK if small else 0.0
	_lead[i] = _rng.randf() * MOST_LEAD
	if _steady[i] == 1:
		_own[i] = 1.0
		size[i] = 1.0
	pace[i] = _own[i]
	_turn[i] = 0.0
	_pounce_at[i] = -INF
	_next_pounce[i] = seconds + _rng.randf() * POUNCE_REST.x
	_dazed_until[i] = -INF
	_rush[i] = 1.0
	_commit_until[i] = INF
	_enlisted[i] = 0


func swap(i: int, last: int) -> void:
	pace[i] = pace[last]
	size[i] = size[last]
	_small[i] = _small[last]
	_steady[i] = _steady[last]
	_phase[i] = _phase[last]
	_beat[i] = _beat[last]
	_sway[i] = _sway[last]
	_own[i] = _own[last]
	_flank[i] = _flank[last]
	_lead[i] = _lead[last]
	_turn[i] = _turn[last]
	_pounce_at[i] = _pounce_at[last]
	_next_pounce[i] = _next_pounce[last]
	_dazed_until[i] = _dazed_until[last]
	_rush[i] = _rush[last]
	_commit_until[i] = _commit_until[last]
	_commit[i] = _commit[last]
	_enlisted[i] = _enlisted[last]


## Enemy i comes with a wave: it swings as wide and rushes as hard as `shape`.
func enlist(i: int, shape: WaveShape) -> void:
	_enlisted[i] = 1
	follow(i, shape)


## Moves like `shape` without counting as one of the wave being fought.
func follow(i: int, shape: WaveShape) -> void:
	_flank[i] *= shape.flank
	if _small[i] == 1:
		_rush[i] = shape.rush


## The wave is over: whoever is left is only part of the crowd.
func discharge(count: int) -> void:
	for i: int in count:
		_enlisted[i] = 0


func enlisted_count(count: int) -> int:
	return _enlisted.slice(0, count).count(1)


## Once a swarm step, before anyone moves.
func begin(delta: float, player_pos: Vector2) -> void:
	seconds += delta
	_tick += 1
	if _target != Vector2.INF and delta > 0.0:
		var speed: Vector2 = ((player_pos - _target) / delta).limit_length(200.0)
		_target_speed = _target_speed.lerp(speed, minf(delta * 8.0, 1.0))
	_target = player_pos


## Bends `along`, the flow field's heading for enemy i, and sets its pace.
## `open` is false beside a wall, where there is no room to wander.
func steer(i: int, along: Vector2, pos: Vector2, open: bool) -> Vector2:
	if _steady[i] == 1 or along == Vector2.ZERO:
		return along
	if _commit_until[i] < seconds:
		_commit_until[i] = INF
		_rush[i] = 1.0
	elif _commit_until[i] != INF:
		return _commit[i]
	var to: Vector2 = _target - pos
	var distance: float = to.length()
	if distance > NEAR:
		if (i + _tick) % FAR_EVERY < 2:
			_wander(i, along, distance)
		return along.rotated(_turn[i] if open else _turn[i] * BY_WALL)
	_wander(i, along, distance)
	if _small[i] == 1:
		if _rush[i] > 1.0:
			_commit_until[i] = seconds + COMMIT_SECONDS
			_commit[i] = to / maxf(distance, 0.001)
			return _commit[i]
		if _pounces(i, distance):
			return to / maxf(distance, 0.001)
	return along.rotated(_turn[i] if open else _turn[i] * BY_WALL)


## Works out how far enemy i is off its line, and its pace.
func _wander(i: int, along: Vector2, distance: float) -> void:
	var far: float = clampf((distance - 40.0) / 160.0, 0.0, 1.0)
	var beat: float = seconds * _beat[i]
	var phase: float = _phase[i]
	var turn: float = (
		(sin(beat * 2.0 + phase) + 0.5 * sin(beat * 4.7 + phase * 3.0))
		* _sway[i] * (0.35 + 0.65 * far)
	)
	if far > 0.0 and _small[i] == 1:
		var side := Vector2(-along.y, along.x)
		var aside: float = (_flank[i] + _target_speed.dot(side) * _lead[i]) * far
		turn += aside / maxf(distance, 120.0)
	_turn[i] = clampf(turn, -MOST_TURN, MOST_TURN)
	var speed: float = _own[i] * _rush[i]
	if _small[i] == 1:
		speed *= 1.0 + SURGE * sin(beat * 1.7 + phase * 2.0)
		if _dazed_until[i] > seconds:
			speed *= DAZE_SPEED
	pace[i] = speed


## Crouches, then leaps, if enemy i is close and rested. True while it does.
func _pounces(i: int, distance: float) -> bool:
	var since: float = seconds - _pounce_at[i]
	if since > CROUCH_SECONDS + LEAP_SECONDS:
		if distance > POUNCE_FROM or distance < POUNCE_LEAST or seconds < _next_pounce[i]:
			return false
		_pounce_at[i] = seconds
		_next_pounce[i] = seconds + _rng.randf_range(POUNCE_REST.x, POUNCE_REST.y)
		since = 0.0
	pace[i] = CROUCH_SPEED if since < CROUCH_SECONDS else LEAP_SPEED
	return true


## True if enemy i flinches when a neighbour dies; about half are dazed too.
func flinch(i: int) -> bool:
	if _small[i] == 0:
		return false
	if _rng.randf() < 0.5:
		_dazed_until[i] = seconds + DAZE_SECONDS
	return true


## How enemy i is drawn: its own size, squashed as it crouches and stretched
## as it leaps, waddling as it runs.
func shape_of(i: int, facing: float, at: Vector2, is_awake: bool) -> Transform2D:
	var scale := Vector2(size[i], size[i])
	if _small[i] == 1 and is_awake:
		facing += sin(seconds * WADDLE_RATE + _phase[i]) * WADDLE
		var since: float = seconds - _pounce_at[i]
		if since < CROUCH_SECONDS:
			scale *= Vector2(0.8, 1.12)
		elif since < CROUCH_SECONDS + LEAP_SECONDS:
			scale *= Vector2(1.22, 0.9)
	return Transform2D(facing, scale, 0.0, at)
