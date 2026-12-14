class_name Containers
extends RefCounted
## Every breakable container in a level (crates, lockers). Intact ones are
## solid cells: they block the player, enemies and both kinds of shot, and
## the flow fields route round them (never through: the swarm does not bash
## them). Player shots, melee and blasts damage them; at zero HP one breaks
## once, its cells open and `changed` tells the raid scene to rebuild the
## fields. Breaking adds no threat. Hit and break events (cue id + position)
## and the indices broken are queued for the caller, which clears them.

var hp := PackedFloat32Array()
var changed: bool = false
var event_ids: Array[StringName] = []
var event_positions := PackedVector2Array()
## Containers broken since the caller last cleared, and the way each was hit.
var broken := PackedInt32Array()
var broken_directions := PackedVector2Array()
## Layout problems found while placing (a footprint that does not fit).
var problems := PackedStringArray()

var _grid: RoomGrid
var _defs: Array[ContainerDef] = []
var _kind := PackedInt32Array()
var _origin: Array[Vector2i] = []
var _index_of_cell: Dictionary[Vector2i, int] = { }


## `cell_ids`: container id per cell, as LevelLayout reads them (a container's
## top-left cell first; its other footprint cells carry the same id).
func _init(grid: RoomGrid, cell_ids: Dictionary, defs: Dictionary) -> void:
	_grid = grid
	for cell: Vector2i in cell_ids:
		if not _index_of_cell.has(cell):
			_place(cell, cell_ids[cell], cell_ids, defs)


func count() -> int:
	return _origin.size()


func def_of(i: int) -> ContainerDef:
	return _defs[_kind[i]]


## Kind index of container i (into kinds()).
func kind_of(i: int) -> int:
	return _kind[i]


## The container kinds in this level, in first-placed order.
func kinds() -> Array[ContainerDef]:
	return _defs


func is_broken(i: int) -> bool:
	return hp[i] <= 0.0


## Container owning `cell` (broken or not), or -1.
func index_at(cell: Vector2i) -> int:
	return _index_of_cell.get(cell, -1)


## Top-left cell of container i.
func origin(i: int) -> Vector2i:
	return _origin[i]


func bounds(i: int) -> Rect2:
	var size: Vector2 = Vector2(def_of(i).footprint()) * RoomGrid.TILE
	return Rect2(Vector2(_origin[i]) * RoomGrid.TILE, size)


func centre(i: int) -> Vector2:
	return bounds(i).get_center()


## Damages container i. Returns true if this broke it.
func damage(i: int, amount: float, direction: Vector2 = Vector2.ZERO) -> bool:
	if i < 0 or i >= count() or is_broken(i) or amount <= 0.0:
		return false
	hp[i] -= amount
	if hp[i] > 0.0:
		_event(&"container_hit", centre(i))
		return false
	hp[i] = 0.0
	_break(i, direction)
	return true


## Damages the container whose cell holds `world`, if any. Returns its index or -1.
func damage_at(world: Vector2, amount: float, direction: Vector2 = Vector2.ZERO) -> int:
	var i: int = index_at(RoomGrid.world_to_cell(world))
	if i < 0 or is_broken(i):
		return -1
	damage(i, amount, direction)
	return i


## Melee: damages every intact container whose nearest point is within
## `reach` of `origin` and inside the arc round `facing`. Returns hits.
func damage_arc(
	origin: Vector2,
	facing: Vector2,
	reach: float,
	arc_degrees: float,
	amount: float,
) -> int:
	var half_arc: float = deg_to_rad(arc_degrees) * 0.5
	var hits: int = 0
	for i: int in count():
		if is_broken(i):
			continue
		var offset: Vector2 = _nearest_point(i, origin) - origin
		if offset.length_squared() > reach * reach:
			continue
		if offset.length_squared() < 1.0 or absf(facing.angle_to(offset)) <= half_arc:
			damage(i, amount, facing)
			hits += 1
	return hits


## Blasts: damages every intact container that overlaps the circle. Returns hits.
func damage_circle(at: Vector2, radius: float, amount: float) -> int:
	var hits: int = 0
	for i: int in count():
		if is_broken(i):
			continue
		var offset: Vector2 = _nearest_point(i, at) - at
		if offset.length_squared() <= radius * radius:
			damage(i, amount, (centre(i) - at).normalized())
			hits += 1
	return hits


func clear_events() -> void:
	event_ids.clear()
	event_positions.clear()
	broken.clear()
	broken_directions.clear()


func _place(cell: Vector2i, id: String, cell_ids: Dictionary, defs: Dictionary) -> void:
	if not defs.has(id):
		problems.append("%s: no container kind '%s'" % [cell, id])
		return
	var def: ContainerDef = defs[id]
	var cells: Array[Vector2i] = []
	for dy: int in def.height:
		for dx: int in def.width:
			var part: Vector2i = cell + Vector2i(dx, dy)
			if cell_ids.get(part, "") != id or _index_of_cell.has(part):
				problems.append("%s: %s needs %s free cells here" % [cell, id, def.footprint()])
				return
			cells.append(part)
	var index: int = count()
	var kind: int = _defs.find(def)
	if kind < 0:
		kind = _defs.size()
		_defs.append(def)
	_kind.append(kind)
	_origin.append(cell)
	hp.append(def.hp)
	for part: Vector2i in cells:
		_index_of_cell[part] = index
		_grid.set_solid(part, true)


func _break(i: int, direction: Vector2) -> void:
	if not def_of(i).solid_when_broken:
		for cell: Vector2i in _index_of_cell:
			if _index_of_cell[cell] == i:
				_grid.set_solid(cell, false)
		changed = true
	broken.append(i)
	broken_directions.append(direction)
	_event(&"container_break", centre(i))


func _nearest_point(i: int, at: Vector2) -> Vector2:
	var rect: Rect2 = bounds(i)
	return Vector2(
		clampf(at.x, rect.position.x, rect.end.x),
		clampf(at.y, rect.position.y, rect.end.y),
	)


func _event(id: StringName, at: Vector2) -> void:
	event_ids.append(id)
	event_positions.append(at)
