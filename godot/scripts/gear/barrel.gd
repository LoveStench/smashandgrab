class_name Barrel
extends RefCounted
## The Scorpion set's dash (DESIGN §7): what you run into is hurt and thrown ahead of
## you, and with the whole set on, a body you throw hurts the first thing it meets.
## Scene-free: GearEffects steps it, BarrelView draws the bodies.

const REACH := 30.0
const KNOCK := 460.0
## How far a body flies, and how many can be in the air.
const FAR := 170.0
const MOST := 16
## Creatures up to this big are thrown; bigger ones are only hurt.
const SMALL := 13.0

var grid: RoomGrid
var bodies: Array[ScorpionFlung] = []
## Where a body hit something this tick (caller clears).
var hits := PackedVector2Array()


## Hurts everything in reach of `at` for `amount` and throws it along `way`, unless its
## id is in `struck`, which grows. The dead fly as bodies that do `body_damage`. Returns
## where they were.
func sweep(
	swarm: SwarmSim,
	at: Vector2,
	way: Vector2,
	amount: float,
	body_damage: float,
	struck: PackedInt32Array,
) -> PackedVector2Array:
	var near := PackedInt32Array()
	var met := PackedVector2Array()
	swarm.buckets.query(at, REACH + swarm.max_radius(), near)
	for j: int in near:
		if j >= swarm.count or swarm.health[j] <= 0.0 or struck.has(swarm.ids[j]):
			continue
		var offset: Vector2 = swarm.positions[j] - at
		if offset.length() > REACH + swarm.radius_of(j):
			continue
		struck.append(swarm.ids[j])
		met.append(swarm.positions[j])
		var thrown: Vector2 = (offset.normalized() + way).normalized()
		if thrown == Vector2.ZERO:
			thrown = way
		if swarm.damage(j, amount, thrown):
			_throw(swarm, j, thrown, body_damage)
		else:
			swarm.knock(j, thrown * KNOCK)
	return met


func step(delta: float, swarm: SwarmSim) -> void:
	for k: int in range(bodies.size() - 1, -1, -1):
		var body: ScorpionFlung = bodies[k]
		body.step(delta)
		if grid != null and grid.is_solid_at(body.at):
			body.spent = true
		elif body.damage > 0.0:
			_meet(swarm, body)
		if body.spent:
			bodies.remove_at(k)


func _throw(swarm: SwarmSim, j: int, way: Vector2, damage: float) -> void:
	if bodies.size() >= MOST or swarm.radius_of(j) > SMALL:
		return
	var body := ScorpionFlung.new()
	body.type = swarm.types[j]
	body.look = swarm.variants[j]
	body.from = swarm.positions[j]
	body.at = body.from
	body.to = body.from + way * FAR
	body.damage = damage
	bodies.append(body)


## It stops in the first thing alive that it meets.
func _meet(swarm: SwarmSim, body: ScorpionFlung) -> void:
	var near := PackedInt32Array()
	swarm.buckets.query(body.at, ScorpionFlung.LOW + swarm.max_radius(), near)
	for j: int in near:
		if j >= swarm.count or swarm.health[j] <= 0.0:
			continue
		if body.at.distance_to(swarm.positions[j]) > ScorpionFlung.LOW + swarm.radius_of(j):
			continue
		var way: Vector2 = body.from.direction_to(body.to)
		swarm.damage(j, body.damage, way)
		swarm.knock(j, way * KNOCK * 0.5)
		body.spent = true
		hits.append(body.at)
		return
