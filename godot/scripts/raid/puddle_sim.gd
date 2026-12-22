class_name PuddleSim
extends RefCounted
## Tar and acid on the floor (Draft 53), scene-free. A puddle hurts and slows
## every creature in it, in ticks. Capped: one more dries up the oldest.

const MAX := 14
const TICK := 0.2
## Pools look flat, so they reach less far up and down than across.
const FLATNESS := 1.3
const SPREAD_SECONDS := 0.17
const DRY_SECONDS := 0.5

var positions := PackedVector2Array()
var guns: Array[WeaponDef] = []
var ages := PackedFloat32Array()

var _clock: float = 0.0
var _near := PackedInt32Array()


func count() -> int:
	return positions.size()


func add(at: Vector2, gun: WeaponDef) -> void:
	if count() >= MAX:
		_remove(0)
	positions.append(at)
	guns.append(gun)
	ages.append(0.0)


func step(delta: float, swarm: SwarmSim, shots: ProjectileSim) -> void:
	for k: int in range(count() - 1, -1, -1):
		ages[k] += delta
		if ages[k] >= guns[k].puddle_seconds:
			_remove(k)
	_clock += delta
	if _clock < TICK:
		return
	_clock -= TICK
	for k: int in count():
		_soak(k, swarm, shots)
	swarm.hit_source = 0


## How big puddle k is now: it spreads as it lands and dries up at the end.
func size(k: int) -> float:
	var left: float = guns[k].puddle_seconds - ages[k]
	var grown: float = minf(ages[k] / SPREAD_SECONDS, 1.0) * clampf(left / DRY_SECONDS, 0.0, 1.0)
	return guns[k].puddle_radius * grown


func clear() -> void:
	while count() > 0:
		_remove(count() - 1)


func _soak(k: int, swarm: SwarmSim, shots: ProjectileSim) -> void:
	var gun: WeaponDef = guns[k]
	swarm.hit_source = shots.source_of(gun)
	_near.clear()
	swarm.buckets.query(positions[k], gun.puddle_radius + swarm.max_radius(), _near)
	for j: int in _near:
		if j >= swarm.count or swarm.health[j] <= 0.0:
			continue
		var offset: Vector2 = swarm.positions[j] - positions[k]
		offset.y *= FLATNESS
		if offset.length() > gun.puddle_radius + 4.0:
			continue
		if gun.slow_scale < 1.0:
			swarm.status.slow(j, gun.slow_scale, TICK * 2.0)
		swarm.status.afflict(j, gun, swarm.hit_source)
		if gun.puddle_dps > 0.0:
			swarm.wear_down(j, gun.puddle_dps * TICK * shots.damage_scale)


func _remove(k: int) -> void:
	positions.remove_at(k)
	guns.remove_at(k)
	ages.remove_at(k)
