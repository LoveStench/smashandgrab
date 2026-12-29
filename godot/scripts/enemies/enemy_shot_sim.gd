class_name EnemyShotSim
extends RefCounted
## Enemy projectiles as packed arrays (pooled, drawn in bulk on the top layer
## in the reserved enemy-fire colour). They fly straight, pass over gaps, stop
## at walls and closed bulkheads, and hurt the player on contact.

const DEFAULT_RADIUS := 4.0
const MAX_RANGE := 720.0

var count: int = 0
var capacity: int = 0
var positions := PackedVector2Array()
var velocities := PackedVector2Array()
var radii := PackedFloat32Array() ## Hit radius of each shot (the view scales to it).
var wall_hits := PackedVector2Array() ## Filled by step(); the caller clears it.
var player_hits := PackedVector2Array() ## Filled by step(); the caller clears it.

var _damage := PackedFloat32Array()
var _remaining := PackedFloat32Array()


func _init(max_shots: int) -> void:
	capacity = max_shots
	positions.resize(capacity)
	velocities.resize(capacity)
	radii.resize(capacity)
	_damage.resize(capacity)
	_remaining.resize(capacity)


func fire(
	origin: Vector2,
	direction: Vector2,
	speed: float,
	damage: float,
	radius: float = DEFAULT_RADIUS,
	reach: float = MAX_RANGE,
) -> bool:
	if count >= capacity or direction == Vector2.ZERO:
		return false
	positions[count] = origin
	velocities[count] = direction.normalized() * speed
	radii[count] = radius
	_damage[count] = damage
	_remaining[count] = reach
	count += 1
	return true


func clear() -> void:
	count = 0
	wall_hits.clear()
	player_hits.clear()


## Moves every shot; returns damage dealt to the player this step.
func step(delta: float, grid: RoomGrid, player_pos: Vector2, player_radius: float) -> float:
	var dealt: float = 0.0
	var i: int = 0
	while i < count:
		var motion: Vector2 = velocities[i] * delta
		positions[i] += motion
		_remaining[i] -= motion.length()
		var reach: float = player_radius + radii[i]
		if positions[i].distance_squared_to(player_pos) <= reach * reach:
			dealt += _damage[i]
			player_hits.append(positions[i])
			_swap_remove(i)
		elif grid.is_solid_at(positions[i]):
			wall_hits.append(positions[i])
			_swap_remove(i)
		elif _remaining[i] <= 0.0:
			_swap_remove(i)
		else:
			i += 1
	return dealt


## Takes every shot out of the air. Returns where they were.
func take_all() -> PackedVector2Array:
	var gone: PackedVector2Array = positions.slice(0, count)
	count = 0
	return gone


## Ends every shot in `box` as if it had met a wall.
func stop_in(box: Rect2) -> void:
	for i: int in range(count - 1, -1, -1):
		if box.has_point(positions[i]):
			wall_hits.append(positions[i])
			_swap_remove(i)


## Removes up to `most` shots that touch the arc in front of `origin` (a slash),
## nearest first. Returns where they were.
func cut_arc(
	origin: Vector2,
	facing: Vector2,
	reach: float,
	half_arc: float,
	most: int,
) -> PackedVector2Array:
	var found: Array[Vector2] = [] # x: distance, y: index.
	for i: int in count:
		var offset: Vector2 = positions[i] - origin
		var gap: float = offset.length() - radii[i]
		if gap <= reach and (gap < 1.0 or absf(facing.angle_to(offset)) <= half_arc):
			found.append(Vector2(gap, i))
	found.sort()
	found.resize(mini(found.size(), maxi(most, 0)))
	var gone := PackedVector2Array()
	for entry: Vector2 in found:
		gone.append(positions[int(entry.y)])
	# From the last index down, so removing one never moves another.
	found.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.y > b.y,
	)
	for entry: Vector2 in found:
		_swap_remove(int(entry.y))
	return gone


func _swap_remove(i: int) -> void:
	var last: int = count - 1
	positions[i] = positions[last]
	velocities[i] = velocities[last]
	radii[i] = radii[last]
	_damage[i] = _damage[last]
	_remaining[i] = _remaining[last]
	count -= 1
