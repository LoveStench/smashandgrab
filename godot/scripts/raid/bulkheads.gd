class_name Bulkheads
extends RefCounted
## Every bulkhead in a level: open, closed (has HP; enemies can only break
## it) or broken (open for good). Closing writes costed door cells into the
## grid so flow fields route through them at a price; opening or breaking
## clears them. `changed` tells the raid scene to rebuild the fields; events
## (cue id + position) are queued for cues and cleared by the caller.

enum State {
	OPEN,
	CLOSED,
	BROKEN,
}

var states := PackedByteArray()
var hp := PackedFloat32Array()
var changed: bool = false
var event_ids: Array[StringName] = []
var event_positions := PackedVector2Array()

var _grid: RoomGrid
var _def: RaidDef
var _cells: Array[Array] = []
var _index_of_cell: Dictionary = { }


func _init(grid: RoomGrid, raid_def: RaidDef, cell_groups: Array[Array]) -> void:
	_grid = grid
	_def = raid_def
	for group: Array in cell_groups:
		var index: int = _cells.size()
		_cells.append(group)
		for cell: Vector2i in group:
			_index_of_cell[cell] = index
	states.resize(_cells.size())
	hp.resize(_cells.size())
	hp.fill(raid_def.bulkhead_hp)


func max_hp() -> float:
	return _def.bulkhead_hp


func count() -> int:
	return _cells.size()


func cells(i: int) -> Array:
	return _cells[i]


## Bulkhead owning `cell`, or -1.
func index_at(cell: Vector2i) -> int:
	return _index_of_cell.get(cell, -1)


func centre(i: int) -> Vector2:
	var sum := Vector2.ZERO
	for cell: Vector2i in _cells[i]:
		sum += RoomGrid.cell_center(cell)
	return sum / _cells[i].size()


## World rectangle covering all of bulkhead i's cells.
func bounds(i: int) -> Rect2:
	var rect := Rect2(Vector2(_cells[i][0]) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE)
	for cell: Vector2i in _cells[i]:
		rect = rect.merge(Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE))
	return rect


## Nearest bulkhead that is not broken and whose centre is within `reach`, or -1.
func nearest(at: Vector2, reach: float) -> int:
	var best: int = -1
	var best_dist: float = reach
	for i: int in _cells.size():
		if states[i] == State.BROKEN:
			continue
		var d: float = _distance_to(i, at)
		if d <= best_dist:
			best = i
			best_dist = d
	return best


## Toggles the nearest bulkhead in reach. Closing is refused while anything
## stands in its cells. Returns true if one changed.
func toggle_nearest(
	at: Vector2,
	swarm: SwarmSim,
	player_pos: Vector2,
	player_radius: float,
) -> bool:
	var i: int = nearest(at, _def.bulkhead_reach)
	if i < 0:
		return false
	if states[i] == State.CLOSED:
		_set_state(i, State.OPEN, &"bulkhead_open")
		return true
	if _occupied(i, swarm, player_pos, player_radius):
		_event(&"bulkhead_blocked", centre(i))
		return false
	_set_state(i, State.CLOSED, &"bulkhead_close")
	return true


## Damage to a closed bulkhead (enemies bashing it). Breaks it at zero.
func damage(i: int, amount: float) -> void:
	if i < 0 or i >= _cells.size() or states[i] != State.CLOSED or amount <= 0.0:
		return
	var cost_before: int = _def.bulkhead_cost(hp[i])
	hp[i] -= amount
	if hp[i] <= 0.0:
		hp[i] = 0.0
		_set_state(i, State.BROKEN, &"bulkhead_break")
		return
	_event(&"bulkhead_hit", centre(i))
	if _def.bulkhead_cost(hp[i]) != cost_before:
		for cell: Vector2i in _cells[i]:
			_grid.set_door(cell, true, _def.bulkhead_cost(hp[i]))
		changed = true


func clear_events() -> void:
	event_ids.clear()
	event_positions.clear()


func _set_state(i: int, state: State, cue: StringName) -> void:
	states[i] = state
	var closed: bool = state == State.CLOSED
	for cell: Vector2i in _cells[i]:
		_grid.set_door(cell, closed, _def.bulkhead_cost(hp[i]))
	changed = true
	_event(cue, centre(i))


func _event(id: StringName, at: Vector2) -> void:
	event_ids.append(id)
	event_positions.append(at)


func _distance_to(i: int, at: Vector2) -> float:
	var best: float = INF
	for cell: Vector2i in _cells[i]:
		best = minf(best, RoomGrid.cell_center(cell).distance_to(at))
	return best


func _occupied(i: int, swarm: SwarmSim, player_pos: Vector2, player_radius: float) -> bool:
	for cell: Vector2i in _cells[i]:
		var rect := Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE)
		if _circle_hits(rect, player_pos, player_radius):
			return true
		if swarm != null and _enemy_in(rect, swarm):
			return true
	return false


func _enemy_in(rect: Rect2, swarm: SwarmSim) -> bool:
	var found := PackedInt32Array()
	swarm.buckets.query(rect.get_center(), RoomGrid.TILE + swarm.max_radius(), found)
	for j: int in found:
		if j < swarm.count and _circle_hits(rect, swarm.positions[j], swarm.radius_of(j)):
			return true
	return false


static func _circle_hits(rect: Rect2, at: Vector2, radius: float) -> bool:
	var nearest_point := Vector2(
		clampf(at.x, rect.position.x, rect.end.x),
		clampf(at.y, rect.position.y, rect.end.y),
	)
	return nearest_point.distance_squared_to(at) < radius * radius
