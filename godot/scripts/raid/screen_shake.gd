class_name ScreenShake
extends RefCounted
## Trauma-based screen shake: events add trauma (0..1), it decays over time,
## and the offset scales with trauma squared so small hits stay subtle and
## big ones punch. Offsets are whole pixels to keep the pixel art crisp.

var trauma: float = 0.0

var _rng := RandomNumberGenerator.new()


func _init(rng_seed: int = 0) -> void:
	_rng.seed = rng_seed


func add(amount: float) -> void:
	trauma = clampf(trauma + maxf(amount, 0.0), 0.0, 1.0)


func tick(delta: float, decay_per_second: float) -> void:
	trauma = maxf(trauma - decay_per_second * delta, 0.0)


## A random offset of up to max_offset * trauma^2 pixels on each axis.
func offset(max_offset: float) -> Vector2:
	var reach: float = max_offset * trauma * trauma
	if reach < 0.5:
		return Vector2.ZERO
	return Vector2(_rng.randf_range(-reach, reach), _rng.randf_range(-reach, reach)).round()
