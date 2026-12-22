class_name GunStrikes
extends RefCounted
## Shots that land at once (Draft 53), scene-free: a cone, a line to the wall,
## lightning that hops, and strings to the nearest creatures. Each returns the
## swarm indices it hurt; walls always stop them.

const LINE_STEP := 6.0
## Where a chain gun looks for its first target: this far along the aim, and
## this far round that point.
const CHAIN_AHEAD := 50.0
const CHAIN_FIRST := 130.0


## Everything within the gun's reach and arc, in sight of `from`.
static func cone(
	swarm: SwarmSim,
	grid: RoomGrid,
	from: Vector2,
	aim: Vector2,
	gun: WeaponDef,
	scale: float,
) -> PackedInt32Array:
	var hits := PackedInt32Array()
	var half: float = deg_to_rad(gun.arc_degrees) * 0.5
	for j: int in _near(swarm, from, gun.max_range):
		var offset: Vector2 = swarm.positions[j] - from
		if offset.length() > gun.max_range + swarm.radius_of(j):
			continue
		if absf(aim.angle_to(offset)) <= half and grid.line_clear(from, swarm.positions[j]):
			_hurt(swarm, j, gun.damage * scale, offset.normalized(), gun.knockback)
			hits.append(j)
	return hits


## Where a line from `from` along `aim` meets a wall (or runs out of reach).
static func wall_along(grid: RoomGrid, from: Vector2, aim: Vector2, reach: float) -> Vector2:
	var travelled: float = 0.0
	while travelled < reach:
		travelled += LINE_STEP
		if grid.is_solid_at(from + aim * travelled):
			return from + aim * travelled
	return from + aim * reach


## Which way a beam that met a wall at `at` goes on: turned back on each axis
## that is blocked.
static func turned_back(grid: RoomGrid, at: Vector2, aim: Vector2) -> Vector2:
	var back: Vector2 = at - aim * LINE_STEP
	var side: bool = grid.is_solid_at(Vector2(at.x, back.y))
	var level: bool = grid.is_solid_at(Vector2(back.x, at.y))
	return Vector2(-aim.x if side or not level else aim.x, -aim.y if level or not side else aim.y)


## Everything touching the line from `from` to `to`, nearest first, up to and
## including the first creature that stops shots (a brute). Returns the hits;
## `stopped` gets the point it ended at if one did.
static func line(
	swarm: SwarmSim,
	from: Vector2,
	to: Vector2,
	gun: WeaponDef,
	scale: float,
	stopped: PackedVector2Array,
) -> PackedInt32Array:
	var along: Vector2 = from.direction_to(to)
	var length: float = from.distance_to(to)
	var found: Array[Vector2] = [] # x: distance along the line, y: index.
	for j: int in _near(swarm, (from + to) * 0.5, length * 0.5):
		var offset: Vector2 = swarm.positions[j] - from
		var ahead: float = offset.dot(along)
		var reach: float = swarm.radius_of(j) + gun.line_width
		if ahead >= -8.0 and ahead <= length + reach and absf(offset.cross(along)) <= reach:
			found.append(Vector2(ahead, j))
	found.sort()
	var hits := PackedInt32Array()
	for entry: Vector2 in found:
		var j := int(entry.y)
		_hurt(swarm, j, gun.damage * scale, along, gun.knockback)
		hits.append(j)
		if swarm.def_of(j).stops_pierce > 0:
			stopped.append(from + along * maxf(entry.x, 0.0))
			break
	return hits


## Hops from the creature nearest the aim to the next nearest, in sight, up to
## `targets` of them.
static func chain(
	swarm: SwarmSim,
	grid: RoomGrid,
	from: Vector2,
	aim: Vector2,
	gun: WeaponDef,
	scale: float,
) -> PackedInt32Array:
	var hits := PackedInt32Array()
	var at: Vector2 = from
	var next: int = _nearest(swarm, grid, from, from + aim * CHAIN_AHEAD, CHAIN_FIRST, hits)
	while next >= 0 and hits.size() < gun.targets:
		hits.append(next)
		_hurt(
			swarm,
			next,
			gun.damage * scale,
			at.direction_to(swarm.positions[next]),
			gun.knockback,
		)
		at = swarm.positions[next]
		next = _nearest(swarm, grid, at, at, gun.jump_reach, hits)
	return hits


## Up to `targets` creatures in reach and sight, big ones first, then nearest.
static func tether(
	swarm: SwarmSim,
	grid: RoomGrid,
	from: Vector2,
	gun: WeaponDef,
	scale: float,
) -> PackedInt32Array:
	var found: Array[Vector2] = [] # x: rank (small is better), y: index.
	for j: int in _near(swarm, from, gun.max_range):
		var gap: float = swarm.positions[j].distance_to(from)
		if gap <= gun.max_range:
			found.append(Vector2(gap - (10000.0 if swarm.def_of(j).is_big() else 0.0), j))
	found.sort()
	var hits := PackedInt32Array()
	for entry: Vector2 in found:
		if hits.size() >= gun.targets:
			break
		var j := int(entry.y)
		if not grid.line_clear(from, swarm.positions[j]):
			continue
		var more: float = gun.big_scale if swarm.def_of(j).is_big() else 1.0
		var pull: Vector2 = swarm.positions[j].direction_to(from)
		_hurt(swarm, j, gun.damage * scale * more, pull, gun.knockback)
		hits.append(j)
	return hits


static func _hurt(swarm: SwarmSim, j: int, amount: float, way: Vector2, knock: float) -> void:
	swarm.damage(j, amount, way)
	swarm.knock(j, way * knock)


static func _near(swarm: SwarmSim, at: Vector2, reach: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	swarm.buckets.query(at, reach + swarm.max_radius(), found)
	var live := PackedInt32Array()
	for j: int in found:
		if j < swarm.count and swarm.health[j] > 0.0:
			live.append(j)
	return live


## The nearest live creature to `centre` within `reach`, in sight of `eye` and
## not in `taken`; -1 if none.
static func _nearest(
	swarm: SwarmSim,
	grid: RoomGrid,
	eye: Vector2,
	centre: Vector2,
	reach: float,
	taken: PackedInt32Array,
) -> int:
	var best: int = -1
	var best_gap: float = reach
	for j: int in _near(swarm, centre, reach):
		var gap: float = swarm.positions[j].distance_to(centre)
		if gap < best_gap and not taken.has(j) and grid.line_clear(eye, swarm.positions[j]):
			best_gap = gap
			best = j
	return best
