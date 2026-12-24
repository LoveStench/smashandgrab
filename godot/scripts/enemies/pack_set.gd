class_name PackSet
extends RefCounted
## Roaming packs: sleeping groups that patrol back and forth along a route
## from their start to a waypoint, cheaply (straight moves between the
## route's corners with wall collision, no field; the route is found once by
## PatrolRoute). When any member wakes (agro range, hurt) the whole pack is
## alerted: every member wakes and the caller wakes nests within the alert
## radius. Members are tracked by stable swarm id.

const ARRIVE := 24.0

## Per pack: member ids, its route (start, corners, waypoint), alerted.
var members: Array[PackedInt32Array] = []
var routes: Array[PackedVector2Array] = []
var alerts := PackedVector2Array() ## Where packs were alerted this step (caller clears).

var _offsets: Array[PackedVector2Array] = [] ## Each member's place in the formation.
var _target := PackedInt32Array() ## The route point the pack walks to.
var _way := PackedInt32Array() ## +1 out to the waypoint, -1 back.
var _alerted := PackedByteArray()


## Adds a pack; `offsets` are the members' places relative to the pack
## (kept while patrolling). Returns its index.
func add(
	member_ids: PackedInt32Array,
	offsets: PackedVector2Array,
	start: Vector2,
	waypoint: Vector2,
) -> int:
	return add_route(member_ids, offsets, PackedVector2Array([start, waypoint]))


## Adds a pack walking `route` (from PatrolRoute.find; one point: it stays).
func add_route(
	member_ids: PackedInt32Array,
	offsets: PackedVector2Array,
	route: PackedVector2Array,
) -> int:
	members.append(member_ids)
	_offsets.append(offsets)
	routes.append(route)
	_target.append(mini(1, route.size() - 1))
	_way.append(1)
	_alerted.append(0)
	return members.size() - 1


func count() -> int:
	return members.size()


func is_alerted(pack: int) -> bool:
	return _alerted[pack] == 1


## Living members (swarm indices) of the nearest pack not yet alerted.
func nearest_quiet(swarm: SwarmSim, at: Vector2) -> PackedInt32Array:
	var best := PackedInt32Array()
	var best_distance: float = INF
	for p: int in members.size():
		if _alerted[p] == 1:
			continue
		var living := PackedInt32Array()
		for i: int in _living(swarm, p):
			if i >= 0:
				living.append(i)
		if living.is_empty():
			continue
		var distance: float = swarm.positions[living[0]].distance_squared_to(at)
		if distance < best_distance:
			best_distance = distance
			best = living
	return best


func step(swarm: SwarmSim, grid: RoomGrid, delta: float, patrol_speed: float) -> void:
	for p: int in members.size():
		if _alerted[p] == 1:
			continue
		var indices: PackedInt32Array = _living(swarm, p)
		if _any_awake(swarm, indices):
			_alert(swarm, p, indices)
		else:
			_patrol(swarm, grid, p, indices, delta * patrol_speed)


## Swarm indices of the pack's living members (-1 for the dead, so the
## list lines up with the member and offset lists).
func _living(swarm: SwarmSim, p: int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for id: int in members[p]:
		indices.append(swarm.index_of_id(id))
	return indices


func _any_awake(swarm: SwarmSim, indices: PackedInt32Array) -> bool:
	for i: int in indices:
		if i >= 0 and swarm.awake[i] == 1:
			return true
	return false


func _alert(swarm: SwarmSim, p: int, indices: PackedInt32Array) -> void:
	_alerted[p] = 1
	var centre := Vector2.ZERO
	var living: int = 0
	for i: int in indices:
		if i >= 0:
			swarm.awake[i] = 1
			centre += swarm.positions[i]
			living += 1
	alerts.append(centre / maxf(living, 1))


func _patrol(
	swarm: SwarmSim,
	grid: RoomGrid,
	p: int,
	indices: PackedInt32Array,
	distance: float,
) -> void:
	if routes[p].size() < 2:
		return
	var goal: Vector2 = routes[p][_target[p]]
	var arrived: bool = false
	for k: int in indices.size():
		var i: int = indices[k]
		if i < 0:
			continue
		var pos: Vector2 = swarm.positions[i]
		var spot: Vector2 = goal + _offsets[p][k]
		if grid.blocks(RoomGrid.world_to_cell(spot), true):
			spot = goal
		var to_goal: Vector2 = spot - pos
		if to_goal.length() <= ARRIVE:
			arrived = true
			continue
		var step: Vector2 = to_goal.normalized() * minf(distance, to_goal.length())
		swarm.positions[i] = GridMover.move(grid, pos, step, swarm.radius_of(i))
		swarm.facings[i] = step.angle()
	if arrived:
		_next_point(p)


## On to the next route point, turning round at either end.
func _next_point(p: int) -> void:
	var next: int = _target[p] + _way[p]
	if next < 0 or next >= routes[p].size():
		_way[p] = -_way[p]
		next = _target[p] + _way[p]
	_target[p] = next
