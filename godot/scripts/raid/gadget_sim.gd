class_name GadgetSim
extends RefCounted
## Mines and turrets left on the floor (Draft 53), scene-free. A mine arms,
## then bursts under the first creature to come close. A turret shoots the
## nearest creature it can see until its time is up, then bursts. `max_out` of
## a gun's own can be out; one more sets off the oldest. With a Daisy chain mod
## (Draft 58) a mine lights the ones near it, and they burst a tick later.

const ARM_SECONDS := 0.4
## A turret looks for a target this often.
const LOOK_SECONDS := 0.15
const TURRET_MUZZLE := 12.0
const NO_TARGET := Vector2.INF

var positions := PackedVector2Array()
var guns: Array[WeaponDef] = []
var ages := PackedFloat32Array()
var facings := PackedFloat32Array()
## Turret shots fired this step, for their cue (the caller clears it).
var fired_at := PackedVector2Array()

var _lit := PackedByteArray() ## 1 for a mine set off by its neighbour.
var _targets := PackedVector2Array()
var _looks := PackedFloat32Array()
var _cooldowns := PackedFloat32Array()
var _near := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _init(rng_seed: int) -> void:
	_rng.seed = rng_seed


func count() -> int:
	return positions.size()


func is_turret(k: int) -> bool:
	return guns[k].payload == "turret"


func add(at: Vector2, gun: WeaponDef, shots: ProjectileSim) -> void:
	var own: int = 0
	var oldest: int = -1
	for k: int in count():
		if guns[k].id == gun.id:
			own += 1
			oldest = k if oldest < 0 else oldest
	if own >= gun.max_out:
		_go_off(oldest, shots)
	positions.append(at)
	guns.append(gun)
	ages.append(0.0)
	facings.append(0.0)
	_lit.append(0)
	_targets.append(NO_TARGET)
	_looks.append(0.0)
	_cooldowns.append(ARM_SECONDS)


func step(delta: float, swarm: SwarmSim, grid: RoomGrid, shots: ProjectileSim) -> void:
	for k: int in range(count() - 1, -1, -1):
		ages[k] += delta
		if is_turret(k):
			_step_turret(k, delta, swarm, grid, shots)
		elif _lit[k] == 1:
			_go_off(k, shots)
		elif ages[k] >= ARM_SECONDS and _nearest(k, guns[k].trigger_radius, swarm, grid) >= 0:
			_go_off(k, shots)


func clear() -> void:
	fired_at.clear()
	while count() > 0:
		_remove(count() - 1)


func _step_turret(
	k: int,
	delta: float,
	swarm: SwarmSim,
	grid: RoomGrid,
	shots: ProjectileSim,
) -> void:
	var gun: WeaponDef = guns[k]
	if ages[k] >= gun.life_seconds:
		_go_off(k, shots)
		return
	_looks[k] -= delta
	if _looks[k] <= 0.0:
		_looks[k] = LOOK_SECONDS
		var target: int = _nearest(k, gun.max_range, swarm, grid)
		_targets[k] = swarm.positions[target] if target >= 0 else NO_TARGET
	_cooldowns[k] = maxf(_cooldowns[k] - delta, 0.0)
	if _targets[k] == NO_TARGET:
		return
	facings[k] = positions[k].angle_to_point(_targets[k])
	if _cooldowns[k] <= 0.0 and gun.turret_rate > 0.0:
		_cooldowns[k] = 1.0 / gun.turret_rate
		var spread: float = deg_to_rad(_rng.randf_range(-0.5, 0.5) * gun.spread_degrees)
		var way := Vector2.from_angle(facings[k] + spread)
		var muzzle: Vector2 = positions[k] + Vector2.from_angle(facings[k]) * TURRET_MUZZLE
		if shots.fire(muzzle, way, gun, gun.shot_style()):
			fired_at.append(muzzle)


func _nearest(k: int, reach: float, swarm: SwarmSim, grid: RoomGrid) -> int:
	_near.clear()
	swarm.buckets.query(positions[k], reach + swarm.max_radius(), _near)
	var best: int = -1
	var best_gap: float = INF
	for j: int in _near:
		if j >= swarm.count or swarm.health[j] <= 0.0:
			continue
		var gap: float = swarm.positions[j].distance_to(positions[k]) - swarm.radius_of(j)
		if gap <= reach and gap < best_gap and grid.line_clear(positions[k], swarm.positions[j]):
			best = j
			best_gap = gap
	return best


func _go_off(k: int, shots: ProjectileSim) -> void:
	shots.burst(positions[k], guns[k], guns[k].bomblet_radius, guns[k].bomblet_damage)
	for other: int in count():
		if other != k and not is_turret(other):
			if positions[other].distance_to(positions[k]) <= guns[k].daisy_reach:
				_lit[other] = 1
	_remove(k)


func _remove(k: int) -> void:
	positions.remove_at(k)
	guns.remove_at(k)
	ages.remove_at(k)
	facings.remove_at(k)
	_lit.remove_at(k)
	_targets.remove_at(k)
	_looks.remove_at(k)
	_cooldowns.remove_at(k)
