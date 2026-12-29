class_name SwarmStatus
extends RefCounted
## What player guns leave on creatures (Draft 53): burning, plague, slow, and
## nailed (carried off by a nail, then pinned to the wall). Packed arrays that
## follow SwarmSim's indices; `on` is 1 for a creature with any of them, so the
## swarm step only reads one byte for the rest. Lasting damage lands in ticks
## of TICK seconds. A plagued creature that dies passes it on.

const TICK := 0.25
## A nailed creature is carried this fast.
const CARRY_SPEED := 420.0
## What a creature set alight by chance burns with, before gear.
const LIGHT_DPS := 7.0
const LIGHT_SECONDS := 2.0
## How far fire jumps from a dead creature, and how often in one step.
const FIRE_REACH := 90.0
const MOST_JUMPS := 12
const MOST_BURNT := 64
const NONE := 0
const CARRIED := 1
const PINNED := 2

var on := PackedByteArray()
var burn := PackedFloat32Array() ## Seconds left.
var plague := PackedFloat32Array()
var nailed := PackedByteArray() ## NONE, CARRIED or PINNED.
## Where a nail reached the wall this step (the caller clears it).
var pinned_at := PackedVector2Array()
## From and to of each plague jump this step (the caller clears it).
var jumps := PackedVector2Array()

## Build lines on worn gear (GearEffects sets them, Draft 76): the chance a shot
## sets a creature alight, how hard and how long everything burns, how much more
## a burning creature takes, and the chance fire jumps when one dies.
var light_chance: float = 0.0
var burn_damage: float = 1.0
var burn_time: float = 1.0
var fuel: float = 1.0
var spread_chance: float = 0.0
## Whether to list creatures that died burning in `burnt_at`.
var keeps_burnt: bool = false
## Where creatures died burning, where one was set alight by chance, and from and
## to of each jump of fire (GearEffects clears them).
var burnt_at := PackedVector2Array()
var lit_at := PackedVector2Array()
var fire_jumps := PackedVector2Array()

var _rng := RandomNumberGenerator.new()
var _fires_at := PackedVector2Array()
var _fires_source := PackedByteArray()
var _burn_dps := PackedFloat32Array()
var _plague_gun: Array[WeaponDef] = []
var _slow := PackedFloat32Array()
var _slow_left := PackedFloat32Array()
var _nail_left := PackedFloat32Array()
var _nail_dir := PackedVector2Array()
var _nail_gun: Array[WeaponDef] = []
var _nail_damage := PackedFloat32Array()
var _source := PackedByteArray()
var _clock: float = 0.0
## Plagued creatures that died, waiting for spread().
var _dead_at := PackedVector2Array()
var _dead_gun: Array[WeaponDef] = []
var _dead_source := PackedByteArray()
var _near := PackedInt32Array()


func _init(capacity: int) -> void:
	_rng.seed = capacity
	on.resize(capacity)
	burn.resize(capacity)
	plague.resize(capacity)
	nailed.resize(capacity)
	_burn_dps.resize(capacity)
	_plague_gun.resize(capacity)
	_slow.resize(capacity)
	_slow_left.resize(capacity)
	_nail_left.resize(capacity)
	_nail_dir.resize(capacity)
	_nail_gun.resize(capacity)
	_nail_damage.resize(capacity)
	_source.resize(capacity)


## Clears creature i's slot (a new spawn).
func reset(i: int) -> void:
	on[i] = 0
	burn[i] = 0.0
	plague[i] = 0.0
	nailed[i] = NONE
	_plague_gun[i] = null
	_nail_gun[i] = null
	_slow_left[i] = 0.0


## A shot of yours, or its blast, hit creature i: what the gun leaves, and the
## chance your gear gives it to catch fire.
func struck(i: int, gun: WeaponDef, source: int, at: Vector2) -> void:
	afflict(i, gun, source)
	if light_chance > 0.0 and not gun.is_effect and _rng.randf() < light_chance:
		ignite(i, LIGHT_DPS, LIGHT_SECONDS, source)
		lit_at.append(at)


## Sets creature i burning. One already alight keeps the hotter, longer fire.
func ignite(i: int, dps: float, seconds: float, source: int) -> void:
	var hot: float = dps * burn_damage
	_burn_dps[i] = maxf(_burn_dps[i], hot) if burn[i] > 0.0 else hot
	burn[i] = maxf(burn[i], seconds * burn_time)
	on[i] = 1
	_source[i] = source


## What a hit from `gun` leaves on creature i. `source` is the gun's number.
func afflict(i: int, gun: WeaponDef, source: int) -> void:
	if gun.burn_seconds > 0.0:
		ignite(i, gun.burn_dps, gun.burn_seconds, source)
	if gun.plague_seconds > 0.0:
		on[i] = 1
		plague[i] = gun.plague_seconds
		_plague_gun[i] = gun
		_source[i] = source


## Slows creature i to `scale` of its speed for `seconds`.
func slow(i: int, scale: float, seconds: float) -> void:
	on[i] = 1
	_slow[i] = scale if _slow_left[i] <= 0.0 else minf(_slow[i], scale)
	_slow_left[i] = maxf(_slow_left[i], seconds)


## Carries creature i off along `direction`; it takes `amount` when it falls.
func nail(i: int, direction: Vector2, gun: WeaponDef, amount: float, source: int) -> void:
	on[i] = 1
	nailed[i] = CARRIED
	_nail_dir[i] = direction.normalized()
	_nail_left[i] = gun.max_range / CARRY_SPEED
	_nail_gun[i] = gun
	_nail_damage[i] = amount
	_source[i] = source


## Creature i's walking speed as a fraction of its own.
func speed_scale(i: int) -> float:
	return _slow[i] if _slow_left[i] > 0.0 else 1.0


## Moves, hurts and frees everything afflicted. Call before the swarm's step.
func step(delta: float, swarm: SwarmSim, grid: RoomGrid) -> void:
	_clock += delta
	var bite: bool = _clock >= TICK
	if bite:
		_clock -= TICK
	for i: int in swarm.count:
		if on[i] == 0:
			continue
		if nailed[i] != NONE:
			_step_nail(i, delta, swarm, grid)
		burn[i] = maxf(burn[i] - delta, 0.0)
		plague[i] = maxf(plague[i] - delta, 0.0)
		_slow_left[i] = maxf(_slow_left[i] - delta, 0.0)
		if bite:
			_bite(i, swarm)
		if burn[i] + plague[i] + _slow_left[i] <= 0.0 and nailed[i] == NONE:
			on[i] = 0


func _bite(i: int, swarm: SwarmSim) -> void:
	var dps: float = _burn_dps[i] if burn[i] > 0.0 else 0.0
	if plague[i] > 0.0:
		dps += _plague_gun[i].plague_dps
	if dps > 0.0:
		swarm.hit_source = _source[i]
		swarm.wear_down(i, dps * TICK)
		swarm.hit_source = 0


func _damage(i: int, amount: float, swarm: SwarmSim) -> void:
	swarm.hit_source = _source[i]
	swarm.damage(i, amount)
	swarm.hit_source = 0


func _step_nail(i: int, delta: float, swarm: SwarmSim, grid: RoomGrid) -> void:
	swarm.flash[i] = maxf(swarm.flash[i] - delta, 0.0)
	_nail_left[i] -= delta
	if nailed[i] == CARRIED:
		var from: Vector2 = swarm.positions[i]
		var motion: Vector2 = _nail_dir[i] * CARRY_SPEED * delta
		var to: Vector2 = GridMover.move(grid, from, motion, swarm.radius_of(i), false)
		swarm.positions[i] = to
		if from.distance_to(to) < motion.length() * 0.5:
			nailed[i] = PINNED
			_nail_left[i] = _nail_gun[i].pin_seconds
			pinned_at.append(to)
			return
	if _nail_left[i] <= 0.0:
		nailed[i] = NONE
		_damage(i, _nail_damage[i], swarm)


## Creature i died and is about to be swapped out.
func on_death(i: int, at: Vector2) -> void:
	if burn[i] > 0.0:
		if keeps_burnt and burnt_at.size() < MOST_BURNT:
			burnt_at.append(at)
		if spread_chance > 0.0 and _fires_at.size() < MOST_JUMPS and _rng.randf() < spread_chance:
			_fires_at.append(at)
			_fires_source.append(_source[i])
	if on[i] == 1 and plague[i] > 0.0:
		_dead_at.append(at)
		_dead_gun.append(_plague_gun[i])
		_dead_source.append(_source[i])


## Passes plague from this step's dead to their healthy neighbours. Call after
## the swarm's step, on fresh buckets.
func spread(swarm: SwarmSim) -> void:
	_spread_fire(swarm)
	for k: int in _dead_at.size():
		var gun: WeaponDef = _dead_gun[k]
		for n: int in gun.plague_jumps:
			var next: int = _nearest_without(plague, swarm, _dead_at[k], gun.plague_reach)
			if next < 0:
				break
			afflict(next, gun, _dead_source[k])
			jumps.append(_dead_at[k])
			jumps.append(swarm.positions[next])
	_dead_at.clear()
	_dead_gun.clear()
	_dead_source.clear()


func _spread_fire(swarm: SwarmSim) -> void:
	for k: int in _fires_at.size():
		var next: int = _nearest_without(burn, swarm, _fires_at[k], FIRE_REACH)
		if next < 0:
			continue
		ignite(next, LIGHT_DPS, LIGHT_SECONDS, _fires_source[k])
		fire_jumps.append(_fires_at[k])
		fire_jumps.append(swarm.positions[next])
	_fires_at.clear()
	_fires_source.clear()


## The nearest live creature within `reach` that has none of `carried` left.
func _nearest_without(
	carried: PackedFloat32Array,
	swarm: SwarmSim,
	at: Vector2,
	reach: float,
) -> int:
	_near.clear()
	swarm.buckets.query(at, reach, _near)
	var best: int = -1
	var best_sq: float = reach * reach
	for j: int in _near:
		if j >= swarm.count or swarm.health[j] <= 0.0 or carried[j] > 0.0:
			continue
		var gap: float = swarm.positions[j].distance_squared_to(at)
		if gap < best_sq:
			best_sq = gap
			best = j
	return best


func clear_events() -> void:
	pinned_at.clear()
	jumps.clear()


## Creature `last` takes slot i (SwarmSim's swap-remove).
func swap(i: int, last: int) -> void:
	on[i] = on[last]
	if on[last] == 0:
		reset(i)
		return
	burn[i] = burn[last]
	plague[i] = plague[last]
	nailed[i] = nailed[last]
	_burn_dps[i] = _burn_dps[last]
	_plague_gun[i] = _plague_gun[last]
	_slow[i] = _slow[last]
	_slow_left[i] = _slow_left[last]
	_nail_left[i] = _nail_left[last]
	_nail_dir[i] = _nail_dir[last]
	_nail_gun[i] = _nail_gun[last]
	_nail_damage[i] = _nail_damage[last]
	_source[i] = _source[last]
