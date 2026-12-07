class_name SwarmSim
extends RefCounted
## All swarm enemies as packed arrays, stepped once per physics tick.
## Movement: shared flow field + decaying knockback, then overlap correction
## against neighbours (positional, so crowd density stays bounded and the
## neighbour checks stay cheap), with wall sliding. Enemies never push the player. Dead enemies are removed at
## the end of each step (swap-remove), so indices are stable within a step.

## Separation runs for half the swarm each tick (alternating), resolving this
## fraction of an overlap when it runs; max push per run in pixels.
const SEPARATION_RESPONSE := 1.0
const MAX_PUSH := 6.0
const BUCKET_SIZE := 16.0
## Each overlapping neighbour slows an enemy's own walk by this fraction, so
## pressure from the back of a crowd does not crush the front.
const CROWD_DAMPING := 0.35
const KNOCKBACK_DECAY := 8.0
const FLASH_TIME := 0.08
const DIRECT_CHASE_CELLS := 1

var count: int = 0
var capacity: int = 0
var positions := PackedVector2Array()
var facings := PackedFloat32Array()
var health := PackedFloat32Array()
var flash := PackedFloat32Array()
var deaths := PackedVector2Array() ## Filled by step(); the caller clears it.
## Direction of the killing hit for each entry in deaths (zero if unknown).
var death_directions := PackedVector2Array()
var buckets: SpatialHash ## Index of current positions; see reindex().

var _def: EnemyDef
var _knock := PackedVector2Array()
var _hit_dir := PackedVector2Array()
var _attack_timer := PackedFloat32Array()
var _neighbours := PackedInt32Array()
var _crowd := PackedByteArray() ## Overlapping neighbours, from the last separation run.
var _tick: int = 0


func _init(def: EnemyDef, max_enemies: int, area: Vector2) -> void:
	_def = def
	capacity = max_enemies
	positions.resize(capacity)
	_knock.resize(capacity)
	_hit_dir.resize(capacity)
	facings.resize(capacity)
	health.resize(capacity)
	flash.resize(capacity)
	_attack_timer.resize(capacity)
	_crowd.resize(capacity)
	buckets = SpatialHash.new(area, BUCKET_SIZE)


func enemy_def() -> EnemyDef:
	return _def


## Adds an enemy; returns its index, or -1 if the swarm is full.
func spawn(at: Vector2) -> int:
	if count >= capacity:
		return -1
	var i: int = count
	positions[i] = at
	facings[i] = 0.0
	health[i] = _def.max_health
	flash[i] = 0.0
	_knock[i] = Vector2.ZERO
	_hit_dir[i] = Vector2.ZERO
	_attack_timer[i] = 0.0
	_crowd[i] = 0
	count += 1
	return i


func clear() -> void:
	count = 0
	deaths.clear()
	death_directions.clear()


## Returns true if this hit killed the enemy. `direction` is the way the hit
## travelled; the last one is reported with the death (for gore).
func damage(i: int, amount: float, direction: Vector2 = Vector2.ZERO) -> bool:
	if i < 0 or i >= count or health[i] <= 0.0:
		return false
	health[i] -= amount
	if direction != Vector2.ZERO:
		_hit_dir[i] = direction.normalized()
	flash[i] = FLASH_TIME
	return health[i] <= 0.0


func knock(i: int, impulse: Vector2) -> void:
	if i >= 0 and i < count:
		_knock[i] += impulse * (1.0 - _def.knockback_resist)


## Moves every enemy and resolves contact attacks. Returns damage dealt to
## the player this step.
func step(
	delta: float,
	grid: RoomGrid,
	field: FlowField,
	player_pos: Vector2,
	player_radius: float,
) -> float:
	reindex()
	_tick += 1
	var dealt: float = 0.0
	var attack_reach: float = _def.radius + player_radius + 4.0
	for i: int in count:
		var pos: Vector2 = _move_one(i, delta, grid, field, player_pos, player_radius)
		dealt += _attack_one(
			i,
			delta,
			pos.distance_squared_to(player_pos) <= attack_reach * attack_reach,
		)
	_remove_dead()
	reindex()
	return dealt


## Rebuilds the bucket index from current positions. step() does this itself;
## call it after spawning if you query before the next step.
func reindex() -> void:
	buckets.rebuild(positions, count)


## Moves enemy i one tick and returns its new position.
func _move_one(
	i: int,
	delta: float,
	grid: RoomGrid,
	field: FlowField,
	player_pos: Vector2,
	player_radius: float,
) -> Vector2:
	var pos: Vector2 = positions[i]
	var push: Vector2 = _separation(i, pos) if (i + _tick) & 1 == 0 else Vector2.ZERO
	var heading: Vector2 = field.heading(pos, player_pos, DIRECT_CHASE_CELLS)
	var speed: float = _def.move_speed / (1.0 + _crowd[i] * CROWD_DAMPING)
	var knock: Vector2 = _knock[i]
	pos = GridMover.move(grid, pos, (heading * speed + knock) * delta + push, _def.radius)
	if knock != Vector2.ZERO:
		_knock[i] = knock * maxf(0.0, 1.0 - KNOCKBACK_DECAY * delta) if knock.length_squared() > 1.0 else Vector2.ZERO
	if flash[i] > 0.0:
		flash[i] = maxf(0.0, flash[i] - delta)
	if pos.distance_squared_to(player_pos) < (_def.radius + player_radius) ** 2:
		pos = _keep_off_player(pos, grid, player_pos, player_radius)
	positions[i] = pos
	if heading != Vector2.ZERO:
		facings[i] = heading.angle()
	return pos


## Displacement that resolves part of this enemy's overlap with neighbours.
func _separation(i: int, pos: Vector2) -> Vector2:
	var push := Vector2.ZERO
	var reach: float = _def.radius * 2.0
	var reach_sq: float = reach * reach
	var crowd: int = 0
	_neighbours.clear()
	buckets.query(pos, reach, _neighbours)
	for j: int in _neighbours:
		var away: Vector2 = pos - positions[j]
		var dist_sq: float = away.length_squared()
		if dist_sq >= reach_sq or j == i:
			continue
		crowd += 1
		if dist_sq < 0.0001:
			push += Vector2.RIGHT.rotated(i) * reach * 0.5
		else:
			var dist: float = sqrt(dist_sq)
			push += away * ((reach - dist) / dist * 0.5)
	_crowd[i] = mini(crowd, 255)
	return (push * SEPARATION_RESPONSE).limit_length(MAX_PUSH)


func _keep_off_player(
	pos: Vector2,
	grid: RoomGrid,
	player_pos: Vector2,
	player_radius: float,
) -> Vector2:
	var min_dist: float = _def.radius + player_radius
	var offset: Vector2 = pos - player_pos
	var dist: float = offset.length()
	if dist >= min_dist or dist < 0.001:
		return pos
	return GridMover.move(grid, pos, offset / dist * (min_dist - dist), _def.radius)


func _attack_one(i: int, delta: float, in_reach: bool) -> float:
	var timer: float = _attack_timer[i]
	if timer > 0.0:
		_attack_timer[i] = maxf(0.0, timer - delta)
		return 0.0
	if not in_reach:
		return 0.0
	_attack_timer[i] = _def.attack_cooldown
	return _def.contact_damage


func _remove_dead() -> void:
	var i: int = 0
	while i < count:
		if health[i] > 0.0:
			i += 1
			continue
		deaths.append(positions[i])
		death_directions.append(_hit_dir[i])
		_swap_remove(i)


func _swap_remove(i: int) -> void:
	var last: int = count - 1
	positions[i] = positions[last]
	facings[i] = facings[last]
	health[i] = health[last]
	flash[i] = flash[last]
	_knock[i] = _knock[last]
	_hit_dir[i] = _hit_dir[last]
	_attack_timer[i] = _attack_timer[last]
	_crowd[i] = _crowd[last]
	count -= 1
