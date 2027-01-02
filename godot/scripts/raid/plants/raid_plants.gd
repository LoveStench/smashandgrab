class_name RaidPlants
extends RefCounted
## The Biodome's tall plants in the raid (DESIGN §8, Draft 110), a tile at a
## time. What sleeps in them cannot be seen, but its plants shake now and then.
## Shots, slashes and blasts cut them, and a creature that wakes bursts the ones
## it lay in. They stop nobody and slow nobody. Pure: the raid scene plays the
## cues and PlantsView draws them.

## Looks for a tile of tall plants.
const KINDS := 4

var def: PlantsDef
## Where some were cut, and where some shook, until the caller clears them.
var burst_at := PackedVector2Array()
var rustle_at := PackedVector2Array()
## Tiles whose plants went since the view last looked; and whether any grew.
var cut: Array[Vector2i] = []
var grew: bool = false
## How long each tile goes on shaking.
var shaking: Dictionary[Vector2i, float] = { }

## What each tile can still take, and what is left where they were cut.
var _left: Dictionary[Vector2i, float] = { }
var _stubs: Dictionary[Vector2i, bool] = { }
var _rng := RandomNumberGenerator.new()
var _until_rustle: float = 0.0


func _init(plants: PlantsDef, cells: Array[Vector2i], rng_seed: int) -> void:
	def = plants
	_rng.seed = rng_seed
	for cell: Vector2i in cells:
		_left[cell] = def.health
	_until_rustle = def.rustle_seconds


func has(cell: Vector2i) -> bool:
	return _left.has(cell)


func count() -> int:
	return _left.size()


## Every tile with tall plants, the furthest from you first, as they are drawn.
func cells() -> Array[Vector2i]:
	return _in_order(_left.keys())


func stubs() -> Array[Vector2i]:
	return _in_order(_stubs.keys())


static func _in_order(keys: Array) -> Array[Vector2i]:
	var sorted: Array[Vector2i] = []
	sorted.assign(keys)
	sorted.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return a.y < b.y or (a.y == b.y and a.x < b.x),
	)
	return sorted


## Which of the looks stands on `cell`.
static func kind_of(cell: Vector2i) -> int:
	return posmod(hash(cell), KINDS)


## Damage to the plants on `cell`. True if that cut them.
func hurt(cell: Vector2i, amount: float) -> bool:
	if not _left.has(cell) or amount <= 0.0:
		return false
	_left[cell] -= amount
	if _left[cell] > 0.0:
		shaking[cell] = def.shake_seconds
		return false
	_left.erase(cell)
	shaking.erase(cell)
	_stubs[cell] = true
	cut.append(cell)
	burst_at.append(RoomGrid.cell_center(cell))
	return true


## Cuts every tile a circle touches. Returns how many.
func cut_circle(at: Vector2, radius: float) -> int:
	var cuts: int = 0
	for cell: Vector2i in cells_touching(at, radius):
		if hurt(cell, INF):
			cuts += 1
	return cuts


## Cuts what a slash meets: tiles whose middle is in the arc.
func cut_arc(origin: Vector2, facing: Vector2, reach: float, arc_degrees: float) -> int:
	var half_arc: float = deg_to_rad(arc_degrees) * 0.5
	var cuts: int = 0
	for cell: Vector2i in cells_touching(origin, reach):
		var way: Vector2 = RoomGrid.cell_center(cell) - origin
		var near: bool = way.length() < RoomGrid.TILE * 0.5
		if near or absf(facing.angle_to(way)) <= half_arc:
			if hurt(cell, INF):
				cuts += 1
	return cuts


## Tiles that come within `radius` of `at`, plants or not.
static func cells_touching(at: Vector2, radius: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var from: Vector2i = RoomGrid.world_to_cell(at - Vector2.ONE * radius)
	var to: Vector2i = RoomGrid.world_to_cell(at + Vector2.ONE * radius)
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			var corner: Vector2 = Vector2(x, y) * RoomGrid.TILE
			var closest: Vector2 = at.clamp(corner, corner + Vector2.ONE * RoomGrid.TILE)
			if closest.distance_to(at) <= radius:
				found.append(Vector2i(x, y))
	return found


## Plants spring up on `cell`. False if some stand there.
func grow(cell: Vector2i) -> bool:
	if _left.has(cell):
		return false
	_left[cell] = def.health
	_stubs.erase(cell)
	grew = true
	return true


## Creatures that woke at these places burst out of their plants.
func wake(places: PackedVector2Array) -> void:
	for at: Vector2 in places:
		if _left.has(RoomGrid.world_to_cell(at)):
			cut_circle(at, def.wake_reach)


## Shakes die down, and now and then a sleeper near `player` stirs.
func step(delta: float, swarm: SwarmSim, player: Vector2) -> void:
	for cell: Vector2i in shaking.keys():
		shaking[cell] -= delta
		if shaking[cell] <= 0.0:
			shaking.erase(cell)
	_until_rustle -= delta
	if _until_rustle > 0.0 or _left.is_empty():
		return
	_until_rustle = def.rustle_seconds * _rng.randf_range(0.6, 1.4)
	var at: Vector2 = _stirring(swarm, player)
	if at != Vector2.INF:
		shaking[RoomGrid.world_to_cell(at)] = def.shake_seconds
		rustle_at.append(at)


## A sleeper hidden near the player, any of them as likely, or INF.
func _stirring(swarm: SwarmSim, player: Vector2) -> Vector2:
	var found: Vector2 = Vector2.INF
	var seen: int = 0
	for i: int in swarm.count:
		if swarm.awake[i] == 1:
			continue
		var at: Vector2 = swarm.positions[i]
		if at.distance_squared_to(player) > def.rustle_reach * def.rustle_reach:
			continue
		if _left.has(RoomGrid.world_to_cell(at)):
			seen += 1
			if _rng.randi_range(1, seen) == 1:
				found = at
	return found


func clear_events() -> void:
	burst_at.clear()
	rustle_at.clear()
