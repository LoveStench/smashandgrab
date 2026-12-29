class_name GoreSplats
extends RefCounted
## Picks the big stains a kill leaves, from the sheet of splat patterns
## (art bible art_gore_splats): which patterns, how many, how big and which way,
## by what made the kill. Cosmetic. The stain view stamps them and clears them.

## What dealt the killing hit. SwarmSim keeps the first three; a gun that
## throws several pellets makes a SHOT a SCATTER (how_of).
enum How {
	SHOT,
	SLASH,
	BLAST,
	SCATTER,
}
## The rows of the sheet.
enum Kind {
	POOL,
	SPRAY,
	GUSH,
	MIST,
	STREAK,
	ARC,
	BURST,
	SMEAR,
	DRIP,
}

## A cell of the sheet (pixels). Each row holds LOOKS cells of blood, then the
## same in the bloater's milk.
const CELL := 96
const LOOKS := 4
## These start at the body and run along the hit; the others sit round it.
const THROWN: Array[Kind] = [Kind.SPRAY, Kind.GUSH, Kind.MIST, Kind.STREAK, Kind.SMEAR]
## From a thrown pattern's start to the middle of its cell (pixels).
const START := 38.0
## A thrown pattern needs this share of its length clear of walls, or the blood
## pools where it fell.
const LEAST_CLEAR := 0.6
const PROBE := 12.0
## Splats a tick; past it each kill only leaves its first ones.
const MOST_PER_TICK := 48
## Drips start this far down the wall's face, and are drawn this big.
const DRIP_TOP := 8.0
const DRIP_SIZE := Vector2(0.5, 0.75)
## What each kind of kill leaves: a list for each step of gore_amount, each
## step added to the ones before. A splat is [patterns to pick from, how far it
## may turn off the hit's line, size].
const PLANS: Dictionary = {
	How.SHOT: [
		[[[Kind.SPRAY, Kind.STREAK, Kind.GUSH], 0.12, 1.0]],
		[[[Kind.POOL], PI, 0.6], [[Kind.MIST, Kind.SPRAY], 0.25, 1.1]],
		[[[Kind.GUSH], 0.2, 1.25], [[Kind.STREAK], 0.35, 1.5], [[Kind.SPRAY], 0.4, 1.4]],
	],
	How.SCATTER: [
		[[[Kind.GUSH], 0.15, 1.15], [[Kind.SPRAY, Kind.MIST], 0.3, 1.2]],
		[[[Kind.POOL], PI, 0.8], [[Kind.STREAK, Kind.GUSH], 0.4, 1.2]],
		[[[Kind.GUSH], 0.45, 1.5], [[Kind.SPRAY], 0.5, 1.7], [[Kind.BURST], PI, 1.0]],
	],
	How.SLASH: [
		[[[Kind.ARC], 0.25, 1.0], [[Kind.SMEAR, Kind.SPRAY], 0.5, 0.9]],
		[[[Kind.POOL], PI, 0.6], [[Kind.SPRAY, Kind.STREAK], 0.6, 1.1]],
		[[[Kind.ARC], 0.3, 1.45], [[Kind.GUSH], 0.6, 1.2], [[Kind.MIST], 0.6, 1.4]],
	],
	How.BLAST: [
		[[[Kind.BURST], PI, 1.1]],
		[[[Kind.GUSH, Kind.SPRAY], 0.5, 1.3], [[Kind.POOL], PI, 0.8]],
		[[[Kind.BURST], PI, 1.6], [[Kind.STREAK, Kind.SPRAY], 0.6, 1.7]],
	],
}

## Since the caller last cleared them: where the middle of each cell goes, its
## turn, its size (y below 0: mirrored) and its cell of the sheet.
var positions := PackedVector2Array()
var angles := PackedFloat32Array()
var sizes := PackedVector2Array()
var cells: Array[Vector2i] = []

var _rng: RandomNumberGenerator
var _this_tick: int = 0


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## How a kill counts here, from what SwarmSim kept and the gun behind it.
static func how_of(kept: int, gun: WeaponDef) -> How:
	if kept == How.SHOT and gun != null and gun.pellets > 1:
		return How.SCATTER
	return kept as How


## How big a creature of this body radius bleeds.
static func size_for(radius: float) -> float:
	return clampf(0.4 + radius * 0.04, 0.6, 1.35)


## A new tick may stamp its own MOST_PER_TICK.
func next_tick() -> void:
	_this_tick = 0


## The splats of a kill at `at`, hit along `direction` (zero: any way). `amount`
## is how many steps of the plan it gets; `milk` turns every second one to milk.
func splash(
	at: Vector2,
	direction: Vector2,
	how: How,
	size: float,
	milk: bool,
	amount: int,
	grid: RoomGrid,
) -> void:
	var angle: float = direction.angle() if direction != Vector2.ZERO else _rng.randf() * TAU
	var steps: Array = PLANS[how]
	var n: int = 0
	for step: int in mini(amount, steps.size()):
		if step > 0 and _this_tick >= MOST_PER_TICK:
			return
		for splat: Array in steps[step]:
			var kinds: Array = splat[0]
			var turned: float = angle + _rng.randf_range(-splat[1], splat[1])
			var big: float = splat[2] * size * _rng.randf_range(0.85, 1.15)
			_throw(kinds[_rng.randi() % kinds.size()], at, turned, big, milk and n % 2 == 0, grid)
			n += 1


## Blood running down the face of the wall whose top edge is at `at`.
func drip(at: Vector2, milk: bool) -> void:
	if _this_tick >= MOST_PER_TICK:
		return
	var size: float = _rng.randf_range(DRIP_SIZE.x, DRIP_SIZE.y)
	_add(Kind.DRIP, at + Vector2(0, DRIP_TOP + RoomGrid.TILE * size), 0.0, size, milk)


func clear() -> void:
	positions.clear()
	angles.clear()
	sizes.clear()
	cells.clear()


func _throw(kind: Kind, at: Vector2, angle: float, size: float, milk: bool, grid: RoomGrid) -> void:
	if not THROWN.has(kind):
		_add(kind, at, angle, size, milk)
		return
	var way: Vector2 = Vector2.from_angle(angle)
	if _clear_ahead(at, way, START * 2.0 * size * LEAST_CLEAR, grid):
		_add(kind, at + way * START * size, angle, size, milk)
	else:
		_add(Kind.POOL, at, angle, size * 0.7, milk)


static func _clear_ahead(at: Vector2, way: Vector2, reach: float, grid: RoomGrid) -> bool:
	if grid == null:
		return true
	for k: int in ceili(reach / PROBE):
		if grid.is_solid_at(at + way * PROBE * (k + 1)):
			return false
	return true


func _add(kind: Kind, at: Vector2, angle: float, size: float, milk: bool) -> void:
	_this_tick += 1
	positions.append(at)
	angles.append(angle)
	sizes.append(Vector2(size, size if _rng.randf() < 0.5 else -size))
	cells.append(Vector2i(_rng.randi() % LOOKS + (LOOKS if milk else 0), kind))
