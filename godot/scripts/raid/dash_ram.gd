class_name DashRam
extends RefCounted
## A dash that hits what it runs through (the Shoulder charge power-up and the
## dash lines on gear), scene-free.


## Hits everything within `reach` of `at` for `amount` and throws it aside, unless
## its id is in `struck`, which grows. Returns where they were.
static func sweep(
	swarm: SwarmSim,
	at: Vector2,
	reach: float,
	amount: float,
	knock: float,
	struck: PackedInt32Array,
) -> PackedVector2Array:
	var near := PackedInt32Array()
	var hits := PackedVector2Array()
	swarm.buckets.query(at, reach + swarm.max_radius(), near)
	for j: int in near:
		if j >= swarm.count or swarm.health[j] <= 0.0 or struck.has(swarm.ids[j]):
			continue
		var offset: Vector2 = swarm.positions[j] - at
		if offset.length() > reach + swarm.radius_of(j):
			continue
		struck.append(swarm.ids[j])
		var way: Vector2 = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
		swarm.damage(j, amount, way)
		swarm.knock(j, way * knock)
		hits.append(swarm.positions[j])
	return hits
