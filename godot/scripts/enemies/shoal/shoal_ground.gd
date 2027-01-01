class_name ShoalGround
extends RefCounted
## What the Shoal knows of the rooms: what is open, how far a way goes, and
## where Her pounce can land. Crates and gaps do not stop a pounce, only walls do.

const STEP := 16.0
## Ways out are felt for in this many directions.
const WAYS := 8

## Finds the way from one place to another across the level: takes both, returns
## a unit vector. The raid sets it; unset, they go straight.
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


## The spot `far` along `angle` from `from`, or as near to it as a walker gets.
func slot(from: Vector2, angle: float, far: float) -> Vector2:
	return from + Vector2.from_angle(angle) * reach(from, angle, far)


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


## How far the player is from `at` on foot, INF if that is too far to tell.
func walk(at: Vector2) -> float:
	return _field.path_pixels(at)


## The way from one place to another, however far.
func route(from: Vector2, to: Vector2) -> Vector2:
	return router.call(from, to) if router.is_valid() else from.direction_to(to)


func away(from: Vector2, prey: Vector2) -> Vector2:
	return _field.heading_away(from, prey)


## Whether nothing but crates and gaps is between them.
func lane(from: Vector2, to: Vector2) -> bool:
	return flight(from, to).distance_squared_to(to) < 1.0


## Where a pounce from `from` at `to` comes down: as far along as the walls let
## it, and never in a gap.
func flight(from: Vector2, to: Vector2) -> Vector2:
	var steps: int = ceili(from.distance_to(to) / STEP)
	var best: Vector2 = from
	for k: int in range(1, steps + 1):
		var at: Vector2 = from.lerp(to, float(k) / steps)
		var cell: Vector2i = RoomGrid.world_to_cell(at)
		if _grid.is_solid(cell):
			if not _is_crate(cell):
				return best
			best = at
		elif not _grid.is_gap(cell):
			best = at
	return best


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


func is_wall(at: Vector2) -> bool:
	return _grid.is_solid_at(at)


## The angles a walker at `from` can get `far` along.
func exits(from: Vector2, far: float) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for k: int in WAYS:
		var angle: float = TAU * k / WAYS
		if reach(from, angle, far) >= far:
			found.append(angle)
	return found


func _blocked(at: Vector2) -> bool:
	return _grid.blocks(RoomGrid.world_to_cell(at), true)


func _is_crate(cell: Vector2i) -> bool:
	return _swarm.smashable.is_valid() and _grid.is_solid(cell) and _swarm.smashable.call(cell)
