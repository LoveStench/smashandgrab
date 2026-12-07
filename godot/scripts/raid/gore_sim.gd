class_name GoreSim
extends RefCounted
## Back-splatter gore from enemy deaths, as packed arrays (cosmetic, no rule
## reads it). A burst throws droplets mostly out of the back of the enemy
## (along the killing shot) with the rest sprayed all round. Droplets slow
## down, paint a streak behind them as they fly and land as a blob. A droplet
## that hits a wall coats the wall: a big blob on the wall plus smears along
## its face. Each stain is a blob (end == position) or a streak from position
## to end. New stains go in a ring buffer that the stain view stamps onto a
## permanent canvas each frame. Numbers come from a FeelDef, read live so the
## tuning panel applies at once.

const SHADES := 3
## A droplet that hits a wall leaves a blob this much bigger on the wall.
const WALL_SPLASH := 1.6
## How far into the wall the coat is painted, in pixels.
const WALL_DEPTH := 3.0

var feel: FeelDef
var droplet_count: int = 0
var droplet_capacity: int = 0
var drop_positions := PackedVector2Array()
var drop_velocities := PackedVector2Array()
var drop_sizes := PackedFloat32Array()
var stain_capacity: int = 0
## Stains ever written; stain k lives at index k % stain_capacity.
var stains_written: int = 0
var stain_positions := PackedVector2Array()
var stain_ends := PackedVector2Array()
var stain_sizes := PackedFloat32Array()
var stain_shades := PackedByteArray()
## Where the first droplet of each burst landed (for the spatter cue). The caller clears it.
var landings := PackedVector2Array()

var _life := PackedFloat32Array()
var _trail := PackedFloat32Array()
var _trail_from := PackedVector2Array()
var _loud := PackedByteArray()
var _rng := RandomNumberGenerator.new()


func _init(feel_def: FeelDef, max_droplets: int, max_stains: int, rng_seed: int = 0) -> void:
	feel = feel_def
	droplet_capacity = max_droplets
	stain_capacity = max_stains
	_rng.seed = rng_seed
	drop_positions.resize(max_droplets)
	drop_velocities.resize(max_droplets)
	drop_sizes.resize(max_droplets)
	_life.resize(max_droplets)
	_trail.resize(max_droplets)
	_trail_from.resize(max_droplets)
	_loud.resize(max_droplets)
	stain_positions.resize(max_stains)
	stain_ends.resize(max_stains)
	stain_sizes.resize(max_stains)
	stain_shades.resize(max_stains)


func clear() -> void:
	droplet_count = 0
	stains_written = 0
	landings.clear()


## Live stains (up to the capacity).
func stain_count() -> int:
	return mini(stains_written, stain_capacity)


## A death at `at`; `direction` is the killing hit's direction (zero = none).
func burst(at: Vector2, direction: Vector2) -> void:
	_burst_stains(at, direction)
	var total: int = feel.gore_droplets
	var dir: Vector2 = direction.normalized()
	var back: int = roundi(total * feel.gore_back_fraction) if dir != Vector2.ZERO else 0
	var half_cone: float = deg_to_rad(feel.gore_cone_degrees) * 0.5
	for k: int in total:
		var velocity: Vector2
		if k < back:
			var angle: float = dir.angle() + _rng.randf_range(-half_cone, half_cone)
			velocity = Vector2.from_angle(angle) * feel.gore_speed * _rng.randf_range(0.4, 1.0)
		else:
			velocity = Vector2.from_angle(_rng.randf() * TAU) * feel.gore_speed * _rng.randf_range(
				0.15,
				0.5,
			)
		_add_droplet(at, velocity, k == 0)


## Moves droplets; ones that hit a wall or run out of flight time land.
func step(delta: float, grid: RoomGrid) -> void:
	var slow: float = maxf(0.0, 1.0 - feel.gore_drag * delta)
	var i: int = 0
	while i < droplet_count:
		if _advance(i, delta, slow, grid):
			i += 1
		else:
			_land(i)
			_swap_remove(i)


func _burst_stains(at: Vector2, direction: Vector2) -> void:
	var size: float = feel.gore_burst_size
	if size <= 0.0:
		return
	_add_stain(at, size)
	var dir: Vector2 = direction.normalized()
	for k: int in 3:
		var jitter := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * size * 0.4
		_add_stain(at + dir * size * (0.5 + 0.4 * k) + jitter, size * _rng.randf_range(0.35, 0.7))


func _add_droplet(at: Vector2, velocity: Vector2, loud: bool) -> void:
	if droplet_count >= droplet_capacity:
		return
	var i: int = droplet_count
	drop_positions[i] = at
	drop_velocities[i] = velocity
	drop_sizes[i] = _rng.randf_range(1.0, maxf(feel.gore_stain_size, 1.0))
	_life[i] = feel.gore_flight_time * _rng.randf_range(0.5, 1.0)
	_trail[i] = 0.0
	_trail_from[i] = at
	_loud[i] = 1 if loud else 0
	droplet_count += 1


## Returns false when droplet i has landed.
func _advance(i: int, delta: float, slow: float, grid: RoomGrid) -> bool:
	drop_velocities[i] *= slow
	var motion: Vector2 = drop_velocities[i] * delta
	var from: Vector2 = drop_positions[i]
	var next: Vector2 = from + motion
	if grid != null and grid.is_solid_at(next):
		_coat_wall(i, from, next, grid)
		return false
	drop_positions[i] = next
	_paint_trail(i, motion.length())
	_life[i] -= delta
	return _life[i] > 0.0


## Every gore_trail_spacing pixels of flight, a streak from the last trail point.
func _paint_trail(i: int, moved: float) -> void:
	var spacing: float = feel.gore_trail_spacing
	if spacing <= 0.0:
		return
	_trail[i] += moved
	if _trail[i] < spacing:
		return
	_trail[i] = fmod(_trail[i], spacing)
	_add_stain(drop_positions[i], maxf(drop_sizes[i] * 0.6, 1.0), _trail_from[i])
	_trail_from[i] = drop_positions[i]


## A blob just inside the wall where the droplet struck, and a smear running
## each way along the wall's face.
func _coat_wall(i: int, from: Vector2, next: Vector2, grid: RoomGrid) -> void:
	var hit_x_face: bool = grid.is_solid_at(Vector2(next.x, from.y))
	var inward := Vector2(signf(next.x - from.x), 0.0) if hit_x_face else Vector2(
		0.0,
		signf(next.y - from.y),
	)
	var along := Vector2(0.0, 1.0) if hit_x_face else Vector2(1.0, 0.0)
	var size: float = drop_sizes[i]
	var on_wall: Vector2 = next + inward * WALL_DEPTH
	_add_stain(on_wall, size * WALL_SPLASH)
	for side: float in [-1.0, 1.0]:
		var reach: float = size * _rng.randf_range(1.5, 4.0)
		_add_stain(on_wall, maxf(size * 0.7, 1.0), on_wall + along * side * reach)
	drop_sizes[i] = size * WALL_SPLASH


func _land(i: int) -> void:
	_add_stain(drop_positions[i], drop_sizes[i])
	if _loud[i] == 1:
		landings.append(drop_positions[i])


## A blob at `at`, or a streak from `at` to `end` when end is given.
func _add_stain(at: Vector2, size: float, end: Vector2 = Vector2.INF) -> void:
	var slot: int = stains_written % stain_capacity
	stain_positions[slot] = at
	stain_ends[slot] = at if end == Vector2.INF else end
	stain_sizes[slot] = size
	stain_shades[slot] = _rng.randi_range(0, SHADES - 1)
	stains_written += 1


func _swap_remove(i: int) -> void:
	var last: int = droplet_count - 1
	drop_positions[i] = drop_positions[last]
	drop_velocities[i] = drop_velocities[last]
	drop_sizes[i] = drop_sizes[last]
	_life[i] = _life[last]
	_trail[i] = _trail[last]
	_trail_from[i] = _trail_from[last]
	_loud[i] = _loud[last]
	droplet_count -= 1
