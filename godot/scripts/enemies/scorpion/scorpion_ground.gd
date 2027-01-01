class_name ScorpionGround
extends RefCounted
## What the Scorpion knows of the rooms: what is open, how far a way goes, and how
## far a charge gets. Crates do not stop it, only walls and gaps do.

const STEP := 16.0

## Finds the way from one place to another across the level: takes both, returns
## a unit vector. The raid sets it; unset, it goes straight.
var router: Callable

var _grid: RoomGrid
var _field: FlowField
var _swarm: SwarmSim


func _init(grid: RoomGrid, field: FlowField, swarm: SwarmSim) -> void:
	_grid = grid
	_field = field
	_swarm = swarm


## How far a walker gets from `from` along `angle`, up to `most`.
func reach(from: Vector2, angle: float, most: float) -> float:
	var way := Vector2.from_angle(angle)
	var gone: float = 0.0
	while gone < most:
		var next: float = minf(gone + STEP, most)
		if _blocked(from + way * (next + STEP * 0.5)):
			return gone
		gone = next
	return most


## Whether a walker can go straight from one to the other.
func open(from: Vector2, to: Vector2) -> bool:
	var far: float = from.distance_to(to)
	var steps: int = ceili(far / STEP)
	for k: int in range(1, steps + 1):
		if _blocked(from.lerp(to, float(k) / steps)):
			return false
	return true


## The way to walk to the player from `from`, round whatever is between.
func way(from: Vector2, prey: Vector2) -> Vector2:
	return _field.heading(from, prey, 1)


## The way from one place to another, however far.
func route(from: Vector2, to: Vector2) -> Vector2:
	return router.call(from, to) if router.is_valid() else from.direction_to(to)


## How far along `way` a charge gets, up to `most`: through crates, not walls or gaps.
func run_up(from: Vector2, way: Vector2, most: float) -> float:
	var gone: float = 0.0
	while gone < most:
		var next: float = minf(gone + STEP, most)
		var cell: Vector2i = RoomGrid.world_to_cell(from + way * (next + STEP * 0.5))
		if _grid.is_gap(cell) or (_grid.is_solid(cell) and not _is_crate(cell)):
			return gone
		gone = next
	return most


## Whether nothing but crates is between them.
func lane(from: Vector2, to: Vector2) -> bool:
	var far: float = from.distance_to(to)
	return run_up(from, from.direction_to(to), far) >= far - STEP


## `at` moved along `lead` as far as a walker would get.
func ahead(at: Vector2, lead: Vector2) -> Vector2:
	return GridMover.move(_grid, at, lead, SwarmSim.DRIVEN_WIDTH)


## The crates within `near` of `at`.
func crates(at: Vector2, near: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var lo: Vector2i = RoomGrid.world_to_cell(at - Vector2(near, near))
	var hi: Vector2i = RoomGrid.world_to_cell(at + Vector2(near, near))
	for y: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			if _is_crate(Vector2i(x, y)):
				found.append(Vector2i(x, y))
	return found


func _blocked(at: Vector2) -> bool:
	return _grid.blocks(RoomGrid.world_to_cell(at), true)


func _is_crate(cell: Vector2i) -> bool:
	return _swarm.smashable.is_valid() and _grid.is_solid(cell) and _swarm.smashable.call(cell)
