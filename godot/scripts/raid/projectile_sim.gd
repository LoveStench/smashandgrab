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
## A few guns add a trait (Draft 53, WeaponDef): shots that skate off walls,
## cut everything they pass through again and again, steer, splinter, carry a
## creature off or stick in a big one. Blasts from anything else a gun leaves
## behind (mines, lobs) join the same list through burst().

const QUERY_SLACK := 4.0
## How far a homing shot looks for a creature.
const HOMING_REACH := 170.0
## Splinters thrown in one step at most.
const MAX_SPLINTERS := 24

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
## The gun behind each number in `guns` (null for 0).
var gun_defs: Array[WeaponDef] = [null]
## What told each apart when it was numbered (WeaponDef.source).
var _keys: Array[String] = [""]
## Rockets that split when they burst this step, and where (GunRig scatters
## their bomblets).
var cluster_at := PackedVector2Array()
var cluster_guns: Array[WeaponDef] = []
## The gun, the cue and the colour of each entry in `blasts`.
var blast_guns: Array[WeaponDef] = []
var blast_cues := PackedStringArray()
var blast_colours := PackedColorArray()
## Bolts stuck in a big creature this step: its id, where on it, which way the
## bolt points, the gun and its number (GunRig takes them).
var stuck_ids := PackedInt32Array()
var stuck_at := PackedVector2Array()
var stuck_along := PackedVector2Array()
var stuck_sources := PackedByteArray()
var stuck_guns: Array[WeaponDef] = []
var _source := PackedByteArray()
var _defs: Array[WeaponDef] = []
var _bounces := PackedInt32Array()
var _blast := PackedFloat32Array() ## Blast radius; 0 for an ordinary shot.
var _blast_player := PackedFloat32Array()
var _blast_container := PackedFloat32Array()
var _candidates := PackedInt32Array()
var _splintered: int = 0
## Raid buff (Stage 6): every player shot deals this much more damage.
var damage_scale: float = 1.0
## What grows here and takes shots; null where nothing does.
var greenery: Greenery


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
	_defs.resize(capacity)
	_bounces.resize(capacity)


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
	_ghost[count] = INF if def.flies_over else 0.0
	_remaining[count] = def.max_range
	_blast[count] = def.blast_radius if def.stick_seconds <= 0.0 else 0.0
	_blast_player[count] = def.blast_player_damage
	_blast_container[count] = def.blast_container_damage
	_source[count] = source_of(def)
	_defs[count] = def
	_bounces[count] = def.bounces
	count += 1
	return true


## The number kills by `def` go down to. Two copies of a gun with different mods
## have a number each.
func source_of(def: WeaponDef) -> int:
	var key: String = def.source()
	var at: int = _keys.find(key)
	if at < 0:
		at = _keys.size()
		_keys.append(key)
		guns.append(def.kill_id())
		gun_defs.append(def)
	return at


## The number kills by something that is not a gun go down to (a machine).
func number_for(id: String) -> int:
	var at: int = _keys.find(id)
	if at < 0:
		at = _keys.size()
		_keys.append(id)
		guns.append(id)
		gun_defs.append(null)
	return at


## Ends every shot in `box` as if it had met a wall.
func stop_in(box: Rect2) -> void:
	for i: int in range(count - 1, -1, -1):
		if box.has_point(positions[i]):
			_stop_at_wall(i, velocities[i])
			_swap_remove(i)


## Shortens the range of the shot just fired (flames differ).
func set_last_range(pixels: float) -> void:
	if count > 0:
		_remaining[count - 1] = pixels


## 1 as a shot leaves the gun, 0 at the end of its range.
func life_left(i: int) -> float:
	return clampf(_remaining[i] / _defs[i].max_range, 0.0, 1.0)


## Adds a blast by `def` at `at` to this step's list.
func burst(at: Vector2, def: WeaponDef, radius: float, damage: float) -> void:
	blasts.append(at)
	blast_radii.append(radius)
	blast_enemy_damage.append(damage * damage_scale)
	blast_player_damage.append(def.blast_player_damage)
	blast_container_damage.append(def.blast_container_damage)
	blast_sources.append(source_of(def))
	blast_guns.append(def)
	blast_cues.append(def.blast_cue)
	blast_colours.append(def.tint())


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
	blast_guns.clear()
	blast_cues.clear()
	blast_colours.clear()
	stuck_ids.clear()
	stuck_at.clear()
	stuck_along.clear()
	stuck_sources.clear()
	stuck_guns.clear()
	cluster_at.clear()
	cluster_guns.clear()


func step(delta: float, grid: RoomGrid, swarm: SwarmSim) -> void:
	_splintered = 0
	var i: int = 0
	while i < count:
		if _advance(i, delta, grid, swarm):
			i += 1
		else:
			_swap_remove(i)
	swarm.hit_source = 0


## Returns false if projectile i is spent.
func _advance(i: int, delta: float, grid: RoomGrid, swarm: SwarmSim) -> bool:
	var def: WeaponDef = _defs[i]
	if def.homing > 0.0:
		_steer(i, delta, def, swarm)
	var motion: Vector2 = velocities[i] * delta
	positions[i] += motion
	_remaining[i] -= motion.length()
	_ghost[i] -= motion.length()
	if grid.is_solid_at(positions[i]):
		if _bounces[i] <= 0:
			_stop_at_wall(i, motion)
			return false
		_bounce(i, motion, grid)
	if greenery != null and _meets_green(i, motion, def):
		return false
	if _ghost[i] <= 0.0 and not _strike(i, def, swarm):
		return false
	if _remaining[i] > 0.0:
		return true
	if _blast[i] > 0.0:
		_explode(i, positions[i])
	return false


## Cuts the plants on the way. True if a seed stopped the shot.
func _meets_green(i: int, motion: Vector2, def: WeaponDef) -> bool:
	var at: Vector2 = positions[i]
	if not greenery.shot(at - motion, at, _damage[i], def.burn_dps > 0.0):
		return false
	if _blast[i] > 0.0:
		_explode(i, at)
	return true


func _stop_at_wall(i: int, motion: Vector2) -> void:
	if _blast[i] > 0.0:
		_explode(i, positions[i] - motion.normalized() * 2.0)
	else:
		_report_wall(i)


func _report_wall(i: int) -> void:
	wall_hits.append(positions[i])
	wall_hit_damage.append(_damage[i] if _blast[i] <= 0.0 else 0.0)
	wall_hit_directions.append(velocities[i].normalized())


## Skates off the wall: turns back on each axis that is blocked.
func _bounce(i: int, motion: Vector2, grid: RoomGrid) -> void:
	_report_wall(i)
	_bounces[i] -= 1
	var back: Vector2 = positions[i] - motion
	var side: bool = grid.is_solid_at(Vector2(positions[i].x, back.y))
	var level: bool = grid.is_solid_at(Vector2(back.x, positions[i].y))
	if side or not level:
		velocities[i].x = -velocities[i].x
	if level or not side:
		velocities[i].y = -velocities[i].y
	positions[i] = back


## Turns a homing shot towards the nearest live creature.
func _steer(i: int, delta: float, def: WeaponDef, swarm: SwarmSim) -> void:
	var at: Vector2 = positions[i]
	_candidates.clear()
	swarm.buckets.query(at, HOMING_REACH, _candidates)
	var best_sq: float = HOMING_REACH * HOMING_REACH
	var target := Vector2.INF
	for j: int in _candidates:
		if j < swarm.count and swarm.health[j] > 0.0:
			var gap: float = swarm.positions[j].distance_squared_to(at)
			if gap < best_sq:
				best_sq = gap
				target = swarm.positions[j]
	if target != Vector2.INF:
		var turn: float = velocities[i].angle_to(target - at)
		var most: float = def.homing * delta
		velocities[i] = velocities[i].rotated(clampf(turn, -most, most))


## Hits what projectile i touches now. False if that spends it.
func _strike(i: int, def: WeaponDef, swarm: SwarmSim) -> bool:
	if def.rehit_seconds > 0.0:
		_cut_all(i, def, swarm)
		return true
	var target: int = _first_hit(positions[i], _radius[i], swarm, def.pin_seconds > 0.0)
	if target < 0:
		return true
	if _blast[i] > 0.0:
		_explode(i, positions[i])
		return false
	var big: bool = swarm.def_of(target).is_big()
	if def.pin_seconds > 0.0 and not big:
		swarm.wake_alone(target)
		swarm.status.nail(target, velocities[i], def, _damage[i], _source[i])
		swarm.status.struck(target, def, _source[i], positions[i])
		enemy_hits.append(positions[i])
		_pierce[i] -= 1
		return _pierce[i] >= 0
	_hit(i, target, swarm)
	if def.stick_seconds > 0.0 and big:
		_stick(i, target, swarm)
		return false
	if _pierce[i] <= 0 or swarm.def_of(target).stops_pierce > 0:
		return false
	_pierce[i] -= 1
	_ghost[i] = (swarm.radius_of(target) + _radius[i]) * 2.0 + 1.0
	return true


## Hurts everything touching projectile i, then waits rehit_seconds of travel.
func _cut_all(i: int, def: WeaponDef, swarm: SwarmSim) -> void:
	_candidates.clear()
	swarm.buckets.query(positions[i], swarm.max_radius() + _radius[i] + QUERY_SLACK, _candidates)
	var cut: bool = false
	for j: int in _candidates.duplicate():
		if j >= swarm.count or swarm.health[j] <= 0.0:
			continue
		var reach: float = swarm.radius_of(j) + _radius[i]
		if swarm.positions[j].distance_squared_to(positions[i]) <= reach * reach:
			_hit(i, j, swarm)
			cut = true
	if cut:
		_ghost[i] = def.projectile_speed * def.rehit_seconds


func _stick(i: int, target: int, swarm: SwarmSim) -> void:
	stuck_ids.append(swarm.ids[target])
	stuck_at.append(positions[i] - swarm.positions[target])
	stuck_along.append(velocities[i].normalized())
	stuck_sources.append(_source[i])
	stuck_guns.append(_defs[i])


func _explode(i: int, at: Vector2) -> void:
	blasts.append(at)
	blast_radii.append(_blast[i])
	blast_enemy_damage.append(_damage[i])
	blast_player_damage.append(_blast_player[i])
	blast_container_damage.append(_blast_container[i])
	blast_sources.append(_source[i])
	blast_guns.append(_defs[i])
	blast_cues.append(_defs[i].blast_cue)
	blast_colours.append(_defs[i].tint())
	if _defs[i].bomblets > 0:
		cluster_at.append(at)
		cluster_guns.append(_defs[i])


func _hit(i: int, target: int, swarm: SwarmSim) -> void:
	var along: Vector2 = velocities[i].normalized()
	swarm.hit_source = _source[i]
	swarm.damage(target, _damage[i], along)
	swarm.knock(target, along * _knockback[i])
	enemy_hits.append(positions[i])
	swarm.status.struck(target, _defs[i], _source[i], positions[i])
	if _defs[i].splinters > 0:
		_splinter(i, along)


## Throws small shots off a hit, ghosting past the creature that took it. Only
## so many a step, so a crowd under a fast gun costs no more than this.
func _splinter(i: int, along: Vector2) -> void:
	if _splintered >= MAX_SPLINTERS:
		return
	_splintered += _defs[i].splinters
	var small: WeaponDef = _defs[i].splinter()
	for k: int in _defs[i].splinters:
		var side: float = lerpf(-0.7, 0.7, (k + 0.5) / _defs[i].splinters)
		if fire(positions[i], along.rotated(side), small, styles[i]):
			_ghost[count - 1] = 24.0


## The first live creature a shot touches. A nail passes ones already nailed.
func _first_hit(pos: Vector2, shot_radius: float, swarm: SwarmSim, nails: bool) -> int:
	_candidates.clear()
	swarm.buckets.query(pos, swarm.max_radius() + shot_radius + QUERY_SLACK, _candidates)
	for j: int in _candidates:
		if j < swarm.count and swarm.health[j] > 0.0:
			if nails and swarm.status.nailed[j] != SwarmStatus.NONE:
				continue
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
	_defs[i] = _defs[last]
	_bounces[i] = _bounces[last]
	count -= 1
