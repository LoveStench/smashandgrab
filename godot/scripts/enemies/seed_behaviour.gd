class_name SeedBehaviour
extends RefCounted
## The Seeder (Draft 110): it keeps its distance, and every fire_interval swells
## for `windup` and throws a ring of seeds round itself. Each lands on open floor
## and grows; then a creature (nest_spawn) climbs out and plants spring up. Shoot
## the seed first and nothing comes. It throws one ring at a time, and none that
## would take the awake swarm past `room`. Uses SwarmSim's ability_timer (until
## the next throw), ability_state (1 while it swells), fleeing and holding.

const SWELLING := 1
## It stops running this many times flee_range away, so it does not dither.
const FAR_ENOUGH := 1.3
## Seconds in the air, and until the first throw once it is awake.
const FLIGHT := 0.45
const FIRST_WAIT := 1.2
## A seed that would land in a wall is tried this much closer, once.
const CLOSER := 0.55
## Shots this close to a seed's middle hit it.
const SEED_RADIUS := 13.0

## How many more creatures may be awake; the raid scene keeps it current.
var room: int = 1000
var plants: RaidPlants

## Each seed: where it lies, where it was thrown from, how long it has been on
## its way or growing (below 0 in the air), how long it needs, what it can take
## and what climbs out.
var spots := PackedVector2Array()
var from := PackedVector2Array()
var ages := PackedFloat32Array()
var grow_for := PackedFloat32Array()
var creatures := PackedInt32Array()

var swells := PackedVector2Array()
var throws := PackedVector2Array()
var hatched := PackedVector2Array()
var popped := PackedVector2Array()

var _health := PackedFloat32Array()
## Who threw it, by SwarmSim id.
var _thrower := PackedInt32Array()
var _at_cell: Dictionary[Vector2i, int] = { }


func count() -> int:
	return spots.size()


func step(
	swarm: SwarmSim,
	grid: RoomGrid,
	delta: float,
	player: Vector2,
	type_of: Dictionary[String, int],
) -> void:
	for i: int in swarm.members("seed"):
		if swarm.awake[i] == 1:
			_step_one(swarm, grid, i, delta, player, type_of)
	if count() > 0:
		_grow(swarm, delta)


func _step_one(
	swarm: SwarmSim,
	grid: RoomGrid,
	i: int,
	delta: float,
	player: Vector2,
	type_of: Dictionary[String, int],
) -> void:
	var def: EnemyDef = swarm.def_of(i)
	if swarm.ability_flags[i] == 0:
		swarm.ability_flags[i] = 1
		swarm.ability_timer[i] = FIRST_WAIT
	swarm.ability_timer[i] -= delta
	if swarm.ability_state[i] == SWELLING:
		swarm.fleeing[i] = 0
		swarm.holding[i] = 1
		if swarm.ability_timer[i] <= 0.0:
			swarm.ability_state[i] = 0
			swarm.ability_timer[i] = def.fire_interval
			_throw(swarm, grid, i, def, type_of)
		return
	var away: float = swarm.positions[i].distance_to(player)
	var enough: float = def.flee_range * (FAR_ENOUGH if swarm.fleeing[i] == 1 else 1.0)
	swarm.fleeing[i] = 1 if away < enough else 0
	swarm.holding[i] = 1 if away >= enough and away < def.attack_range else 0
	if swarm.ability_timer[i] <= 0.0 and away < def.attack_range and _may_throw(swarm.ids[i], def):
		swarm.ability_state[i] = SWELLING
		swarm.ability_timer[i] = def.windup
		swells.append(swarm.positions[i])


func _may_throw(id: int, def: EnemyDef) -> bool:
	return not _thrower.has(id) and room >= count() + def.seeds


func _throw(
	swarm: SwarmSim,
	grid: RoomGrid,
	i: int,
	def: EnemyDef,
	type_of: Dictionary[String, int],
) -> void:
	var at: Vector2 = swarm.positions[i]
	throws.append(at)
	for k: int in def.seeds:
		var way := Vector2.from_angle((k + 0.5 * (swarm.ids[i] & 1)) * TAU / def.seeds)
		for share: float in [1.0, CLOSER]:
			var cell: Vector2i = RoomGrid.world_to_cell(at + way * def.seed_ring * share)
			if _is_open(grid, at, cell):
				_add(at, cell, def, type_of.get(def.nest_spawn, 0), swarm.ids[i])
				break


func _is_open(grid: RoomGrid, at: Vector2, cell: Vector2i) -> bool:
	if grid.is_solid(cell) or grid.is_gap(cell) or grid.is_vent(cell) or _at_cell.has(cell):
		return false
	return grid.line_clear(at, RoomGrid.cell_center(cell))


func _add(at: Vector2, cell: Vector2i, def: EnemyDef, creature: int, thrower: int) -> void:
	_at_cell[cell] = count()
	spots.append(RoomGrid.cell_center(cell))
	from.append(at)
	ages.append(-FLIGHT)
	grow_for.append(def.seed_grow)
	creatures.append(creature)
	_health.append(def.seed_health)
	_thrower.append(thrower)


func _grow(swarm: SwarmSim, delta: float) -> void:
	for k: int in range(count() - 1, -1, -1):
		ages[k] += delta
		if ages[k] < grow_for[k]:
			continue
		var at: Vector2 = spots[k]
		if swarm.spawn(at, creatures[k], true) >= 0:
			hatched.append(at)
			if plants != null:
				plants.grow(RoomGrid.world_to_cell(at))
		_remove(k)


## 0 as it lands, 1 as it opens; below 0 in the air (-1 as it is thrown).
func grown(k: int) -> float:
	return ages[k] / FLIGHT if ages[k] < 0.0 else ages[k] / grow_for[k]


## A shot at `at`, in `cell`. True if it hit a seed on the floor.
func hit(cell: Vector2i, at: Vector2, damage: float) -> bool:
	var k: int = _at_cell.get(cell, -1)
	if k < 0 or ages[k] < 0.0 or at.distance_to(spots[k]) > SEED_RADIUS:
		return false
	_health[k] -= damage
	if _health[k] <= 0.0:
		_pop(k)
	return true


## Everything in a circle is gone, whatever it could take.
func crush(at: Vector2, radius: float) -> void:
	for k: int in range(count() - 1, -1, -1):
		if ages[k] >= 0.0 and spots[k].distance_to(at) <= radius + SEED_RADIUS:
			_pop(k)


func slash(origin: Vector2, facing: Vector2, reach: float, arc_degrees: float) -> int:
	var half_arc: float = deg_to_rad(arc_degrees) * 0.5
	var met: int = 0
	for k: int in range(count() - 1, -1, -1):
		var way: Vector2 = spots[k] - origin
		if ages[k] < 0.0 or way.length() > reach + SEED_RADIUS:
			continue
		if way.length() < SEED_RADIUS or absf(facing.angle_to(way)) <= half_arc:
			_pop(k)
			met += 1
	return met


func _pop(k: int) -> void:
	popped.append(spots[k])
	_remove(k)


func _remove(k: int) -> void:
	var last: int = count() - 1
	_at_cell.erase(RoomGrid.world_to_cell(spots[k]))
	if k != last:
		_at_cell[RoomGrid.world_to_cell(spots[last])] = k
		spots[k] = spots[last]
		from[k] = from[last]
		ages[k] = ages[last]
		grow_for[k] = grow_for[last]
		creatures[k] = creatures[last]
		_health[k] = _health[last]
		_thrower[k] = _thrower[last]
	spots.resize(last)
	from.resize(last)
	ages.resize(last)
	grow_for.resize(last)
	creatures.resize(last)
	_health.resize(last)
	_thrower.resize(last)


func clear_events() -> void:
	swells.clear()
	throws.clear()
	hatched.clear()
	popped.clear()
