class_name EntryDebris
extends RefCounted
## The impact's debris (Draft 50): sparks and hull shards burst out of the
## breach towards the camera, spread round it and slow, then fade. Seeded,
## so a hulk's impact always looks the same. Screen space.

const SPARK_SPEED := Vector2(380.0, 1100.0)
const SHARD_SPEED := Vector2(160.0, 520.0)
const SPARK_LIFE := Vector2(0.18, 0.5)
const SHARD_LIFE := Vector2(0.35, 0.6)
const SHARD_SIZE := Vector2(32.0, 72.0)
## Speed kept per second (space drag, so the burst reads as a burst).
const DRAG := 0.08

var positions := PackedVector2Array()
var velocities := PackedVector2Array()
var ages := PackedFloat32Array()
var lives := PackedFloat32Array()
## 0 for a spark; a shard's size in px.
var sizes := PackedFloat32Array()
var spins := PackedFloat32Array()

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value


func count() -> int:
	return positions.size()


## Bursts `sparks` sparks and `shards` shards out of `at`.
func burst(at: Vector2, sparks: int, shards: int) -> void:
	for k: int in sparks:
		_add(at, SPARK_SPEED, SPARK_LIFE, 0.0)
	for k: int in shards:
		_add(at, SHARD_SPEED, SHARD_LIFE, _rng.randf_range(SHARD_SIZE.x, SHARD_SIZE.y))


## Moves everything on; spent pieces are dropped.
func step(delta: float) -> void:
	var keep: float = pow(DRAG, delta)
	var i: int = 0
	while i < positions.size():
		ages[i] += delta
		if ages[i] >= lives[i]:
			_remove(i)
			continue
		velocities[i] *= keep
		positions[i] += velocities[i] * delta
		i += 1


## 1 when new, 0 when spent.
func fade(i: int) -> float:
	return 1.0 - clampf(ages[i] / lives[i], 0.0, 1.0)


func _add(at: Vector2, speed: Vector2, life: Vector2, size: float) -> void:
	var dir: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
	positions.append(at + dir * _rng.randf_range(0.0, 24.0))
	velocities.append(dir * _rng.randf_range(speed.x, speed.y))
	ages.append(0.0)
	lives.append(_rng.randf_range(life.x, life.y))
	sizes.append(size)
	spins.append(_rng.randf_range(-14.0, 14.0))


func _remove(i: int) -> void:
	positions.remove_at(i)
	velocities.remove_at(i)
	ages.remove_at(i)
	lives.remove_at(i)
	sizes.remove_at(i)
	spins.remove_at(i)
