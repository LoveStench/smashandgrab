class_name ProjectileSim
extends RefCounted
## Player projectiles as packed arrays (pooled, drawn in bulk). Each step
## moves them, stops them at walls and range, and damages the first live enemy
## they touch. A piercing shot carries on through `pierce` more enemies
## (never through a creature with stops_pierce, which it stops in); after
## each hit it passes harmlessly for long enough to clear that enemy (indices
## are not stable across swarm steps, so it cannot remember which one it hit).
## Impacts are reported in wall_hits / enemy_hits for cues.
## A shot from a weapon that explodes (the RPG) does not hit anything
## itself: it bursts at the first enemy or wall it reaches, or at the end of
## its range, and is reported in `blasts` (with its radius and damages) for
## the caller to apply, as grenade blasts are.

const QUERY_SLACK := 4.0

var count: int = 0
var capacity: int = 0
var positions := PackedVector2Array()
var velocities := PackedVector2Array()
var styles := PackedInt32Array() ## Caller-defined look (WeaponDef.SHOT_ARTS).
var wall_hits := PackedVector2Array() ## Filled by step(); the caller clears it.
var enemy_hits := PackedVector2Array() ## Filled by step(); the caller clears it.
## Per wall hit: the shot's damage and direction (containers take them).
var wall_hit_damage := PackedFloat32Array()
var wall_hit_directions := PackedVector2Array()
## Filled by step(); the caller applies and clears them (clear_hits).
var blasts := PackedVector2Array()
var blast_radii := PackedFloat32Array()
var blast_enemy_damage := PackedFloat32Array()
var blast_player_damage := PackedFloat32Array()
var blast_container_damage := PackedFloat32Array()

var _damage := PackedFloat32Array()
var _knockback := PackedFloat32Array()
var _radius := PackedFloat32Array()
var _pierce := PackedInt32Array()
var _ghost := PackedFloat32Array() ## Distance left before it can hit again.
var _remaining := PackedFloat32Array()
## The gun each blast came from (index into guns, as SwarmSim.hit_source).
var blast_sources := PackedByteArray()
## What shots are put down to (WeaponDef.kill_id), numbered from 1 as each gun
## first fires; 0 is nothing.
var guns: Array[String] = [""]
var _source := PackedByteArray()
var _blast := PackedFloat32Array() ## Blast radius; 0 for an ordinary shot.
var _blast_player := PackedFloat32Array()
var _blast_container := PackedFloat32Array()
var _candidates := PackedInt32Array()
## Raid buff (Stage 6): every player shot deals this much more damage.
var damage_scale: float = 1.0


func _init(max_projectiles: int) -> void:
	capacity = max_projectiles
	positions.resize(capacity)
	velocities.resize(capacity)
	styles.resize(capacity)
	_damage.resize(capacity)
	_knockback.resize(capacity)
	_radius.resize(capacity)
	_pierce.resize(capacity)
	_ghost.resize(capacity)
	_remaining.resize(capacity)
	_blast.resize(capacity)
	_blast_player.resize(capacity)
	_blast_container.resize(capacity)
	_source.resize(capacity)


## Fires one projectile; returns false if the pool is full.
func fire(origin: Vector2, direction: Vector2, def: WeaponDef, style: int) -> bool:
	if count >= capacity or direction == Vector2.ZERO:
		return false
	positions[count] = origin
	velocities[count] = direction.normalized() * def.projectile_speed
	styles[count] = style
	_damage[count] = def.damage * damage_scale
	_knockback[count] = def.knockback
	_radius[count] = def.shot_radius
	_pierce[count] = def.pierce
	_ghost[count] = 0.0
	_remaining[count] = def.max_range
	_blast[count] = def.blast_radius
	_blast_player[count] = def.blast_player_damage
	_blast_container[count] = def.blast_container_damage
	_source[count] = _source_of(def.kill_id())
	count += 1
	return true


func _source_of(gun: String) -> int:
	var at: int = guns.find(gun)
	if at < 0:
		at = guns.size()
		guns.append(gun)
	return at


func clear() -> void:
	count = 0
	clear_hits()


## Empties the impact reports (the caller does this after its cues).
func clear_hits() -> void:
	wall_hits.clear()
	wall_hit_damage.clear()
	wall_hit_directions.clear()
	enemy_hits.clear()
	blasts.clear()
	blast_radii.clear()
	blast_enemy_damage.clear()
	blast_player_damage.clear()
	blast_container_damage.clear()
	blast_sources.clear()


func step(delta: float, grid: RoomGrid, swarm: SwarmSim) -> void:
	var i: int = 0
	while i < count:
		if _advance(i, delta, grid, swarm):
			i += 1
		else:
			_swap_remove(i)
	swarm.hit_source = 0


## Returns false if projectile i is spent.
func _advance(i: int, delta: float, grid: RoomGrid, swarm: SwarmSim) -> bool:
	var motion: Vector2 = velocities[i] * delta
	positions[i] += motion
	_remaining[i] -= motion.length()
	_ghost[i] -= motion.length()
	if grid.is_solid_at(positions[i]):
		if _blast[i] > 0.0:
			_explode(i, positions[i] - motion.normalized() * 2.0)
			return false
		wall_hits.append(positions[i])
		wall_hit_damage.append(_damage[i])
		wall_hit_directions.append(velocities[i].normalized())
		return false
	if _ghost[i] <= 0.0:
		var target: int = _first_hit(positions[i], _radius[i], swarm)
		if target >= 0 and _blast[i] > 0.0:
			_explode(i, positions[i])
			return false
		if target >= 0:
			_hit(i, target, swarm)
			if _pierce[i] <= 0 or swarm.def_of(target).stops_pierce > 0:
				return false
			_pierce[i] -= 1
			_ghost[i] = (swarm.radius_of(target) + _radius[i]) * 2.0 + 1.0
	if _remaining[i] > 0.0:
		return true
	if _blast[i] > 0.0:
		_explode(i, positions[i])
	return false


func _explode(i: int, at: Vector2) -> void:
	blasts.append(at)
	blast_radii.append(_blast[i])
	blast_enemy_damage.append(_damage[i])
	blast_player_damage.append(_blast_player[i])
	blast_container_damage.append(_blast_container[i])
	blast_sources.append(_source[i])


func _hit(i: int, target: int, swarm: SwarmSim) -> void:
	var along: Vector2 = velocities[i].normalized()
	swarm.hit_source = _source[i]
	swarm.damage(target, _damage[i], along)
	swarm.knock(target, along * _knockback[i])
	enemy_hits.append(positions[i])


func _first_hit(pos: Vector2, shot_radius: float, swarm: SwarmSim) -> int:
	_candidates.clear()
	swarm.buckets.query(pos, swarm.max_radius() + shot_radius + QUERY_SLACK, _candidates)
	for j: int in _candidates:
		if j < swarm.count and swarm.health[j] > 0.0:
			var reach: float = swarm.radius_of(j) + shot_radius
			if swarm.positions[j].distance_squared_to(pos) <= reach * reach:
				return j
	return -1


func _swap_remove(i: int) -> void:
	var last: int = count - 1
	positions[i] = positions[last]
	velocities[i] = velocities[last]
	styles[i] = styles[last]
	_damage[i] = _damage[last]
	_knockback[i] = _knockback[last]
	_radius[i] = _radius[last]
	_pierce[i] = _pierce[last]
	_ghost[i] = _ghost[last]
	_remaining[i] = _remaining[last]
	_blast[i] = _blast[last]
	_blast_player[i] = _blast_player[last]
	_blast_container[i] = _blast_container[last]
	_source[i] = _source[last]
	count -= 1
