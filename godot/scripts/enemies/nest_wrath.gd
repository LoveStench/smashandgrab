class_name NestWrath
extends RefCounted
## Breaking a nest wakes the nearest roaming pack as elites (Draft 59, the
## Fourth Deepening); with no pack left asleep, the nearest sleepers instead.
## Nothing is spawned, so the swarm never grows past its budget.


## Turns and wakes up to `amount` creatures nearest `at`. Returns where the
## first one stood, or INF if there was nobody to wake.
static func answer(
	swarm: SwarmSim,
	packs: PackSet,
	type_of: Dictionary[String, int],
	at: Vector2,
	amount: int,
) -> Vector2:
	var group: PackedInt32Array = packs.nearest_quiet(swarm, at)
	if group.is_empty():
		group = _sleepers_near(swarm, at, amount)
	var first := Vector2.INF
	for i: int in group.slice(0, amount):
		var elite: int = type_of.get(EnemyDef.elite_id(swarm.def_of(i).id), -1)
		if elite >= 0:
			swarm.become(i, elite)
		swarm.wake_alone(i)
		if first == Vector2.INF:
			first = swarm.positions[i]
	return first


static func _sleepers_near(swarm: SwarmSim, at: Vector2, amount: int) -> PackedInt32Array:
	var found: Array[int] = []
	for i: int in swarm.count:
		if swarm.awake[i] == 0 and not swarm.def_of(i).is_anchored():
			found.append(i)
	found.sort_custom(
		func(a: int, b: int) -> bool:
			return (
				swarm.positions[a].distance_squared_to(at)
				< swarm.positions[b].distance_squared_to(at)
			),
	)
	return PackedInt32Array(found.slice(0, amount))
