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
) -> bool:
	if count >= capacity or direction == Vector2.ZERO:
		return false
	positions[count] = origin
	velocities[count] = direction.normalized() * speed
	radii[count] = radius
	_damage[count] = damage
	_remaining[count] = MAX_RANGE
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


func _swap_remove(i: int) -> void:
	var last: int = count - 1
	positions[i] = positions[last]
	velocities[i] = velocities[last]
	radii[i] = radii[last]
	_damage[i] = _damage[last]
	_remaining[i] = _remaining[last]
	count -= 1
