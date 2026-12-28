class_name PatternShots
extends RefCounted
## Puts the bullets of a pattern in the air (Draft 68): exact, evenly spaced,
## with a gap in every one. Pure: it only knows where the shooters, the player
## and the walls are.

## A wall needs this many bullets' width of open floor.
const LEAST_WALL := 6
## The nearest a wall starts to the player: over a second to find the hole.
const WALL_NEAR := 140.0
## The hole is not where you stand, and not further than you can run.
const HOLE_NEAR := 65.0
const HOLE_FAR := 170.0
## Bullets leave a body's edge, not its middle.
const MUZZLE := 12.0

var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## A spread at the player; every second volley is turned by half a gap, so
## standing still in the last hole does not work.
func fan(
	pattern: ShotPattern,
	from: Vector2,
	player: Vector2,
	volley: int,
	shots: EnemyShotSim,
) -> void:
	var step: float = deg_to_rad(pattern.spread_degrees)
	var aim: float = from.angle_to_point(player) + (volley % 2) * step * 0.5
	for k: int in pattern.shots:
		_shoot(pattern, from, aim + (k - (pattern.shots - 1) * 0.5) * step, MUZZLE, shots)


## A circle of bullets out of a burst body.
func ring(pattern: ShotPattern, at: Vector2, shots: EnemyShotSim) -> void:
	var turn: float = _rng.randf() * TAU
	for k: int in pattern.shots:
		_shoot(pattern, at, turn + TAU * k / pattern.shots, MUZZLE, shots)


## Where a wall's bullets start: a line across the room, square to its walls,
## between the shooters and the player, with one hole. Empty where the floor is
## too narrow for one from either side.
func plan_wall(
	pattern: ShotPattern,
	from: PackedVector2Array,
	player: Vector2,
	grid: RoomGrid,
) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for at: Vector2 in from:
		middle += at / from.size()
	var offset: Vector2 = player - middle
	var ways: Array[Vector2] = [_axis(offset.x, Vector2.RIGHT), _axis(offset.y, Vector2.DOWN)]
	if absf(offset.y) > absf(offset.x):
		ways.reverse()
	for way: Vector2 in ways:
		var start: float = maxf(absf(offset.dot(way)), WALL_NEAR)
		for apart: float in [start, (start + WALL_NEAR) * 0.5, WALL_NEAR]:
			var line: PackedVector2Array = _line_at(pattern, player - way * apart, player, grid)
			if not line.is_empty():
				return line
	return PackedVector2Array()


func _line_at(
	pattern: ShotPattern,
	base: Vector2,
	player: Vector2,
	grid: RoomGrid,
) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not grid.line_clear(base, player):
		return points
	var side: Vector2 = base.direction_to(player).orthogonal()
	var slots: PackedInt32Array = lanes(
		pattern,
		open_slots(pattern, base, side, grid),
		base,
		player,
		grid,
	)
	if slots.size() < LEAST_WALL:
		return points
	var hole: float = pick_hole(pattern, slots)
	for slot: int in slots:
		var off: float = slot * pattern.spacing
		if absf(off - hole) >= pattern.hole:
			points.append(base + side * off)
	return points


## Sends a planned wall on its way.
func wall(
	pattern: ShotPattern,
	line: PackedVector2Array,
	along: Vector2,
	shots: EnemyShotSim,
) -> void:
	for at: Vector2 in line:
		_shoot(pattern, at, along.angle(), 0.0, shots)


## The bullets of the line that stand on open floor, out from its middle to the
## first wall on each side.
func open_slots(
	pattern: ShotPattern,
	base: Vector2,
	side: Vector2,
	grid: RoomGrid,
) -> PackedInt32Array:
	var slots := PackedInt32Array()
	if grid.is_solid_at(base):
		return slots
	slots.append(0)
	for way: int in [-1, 1]:
		for k: int in range(1, pattern.shots / 2 + 1):
			if not grid.line_clear(base, base + side * way * k * pattern.spacing):
				break
			slots.append(way * k)
	return slots


## The slots whose bullets get as far as the player before a wall stops them.
func lanes(
	pattern: ShotPattern,
	slots: PackedInt32Array,
	base: Vector2,
	player: Vector2,
	grid: RoomGrid,
) -> PackedInt32Array:
	var clear := PackedInt32Array()
	var ahead: Vector2 = player - base
	var side: Vector2 = ahead.normalized().orthogonal()
	for slot: int in slots:
		var at: Vector2 = base + side * slot * pattern.spacing
		if grid.line_clear(at, at + ahead):
			clear.append(slot)
	return clear


## Where the hole is, along the line: a short run from the player, in one of
## the open lanes.
func pick_hole(pattern: ShotPattern, slots: PackedInt32Array) -> float:
	var good := PackedFloat32Array()
	for slot: int in slots:
		var off: float = slot * pattern.spacing
		if absf(off) >= HOLE_NEAR and absf(off) <= HOLE_FAR:
			good.append(off)
	return 0.0 if good.is_empty() else good[_rng.randi_range(0, good.size() - 1)]


func _shoot(
	pattern: ShotPattern,
	from: Vector2,
	angle: float,
	muzzle: float,
	shots: EnemyShotSim,
) -> void:
	var way := Vector2.from_angle(angle)
	var at: Vector2 = from + way * muzzle
	shots.fire(at, way, pattern.speed, pattern.damage, pattern.radius, pattern.reach)


static func _axis(offset: float, way: Vector2) -> Vector2:
	return way if offset >= 0.0 else -way
