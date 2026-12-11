class_name BulletField
extends RefCounted
## A pool of straight-flying bullets in packed arrays (CLAUDE.md bullet
## budget): no node per bullet and no physics, drawn in one MultiMesh by the
## scene. Live bullets are [0, count); removing one swaps the last into its
## place. Bullets leaving the field (plus a margin) are culled. A full pool
## refuses new bullets (counted in `refused`) rather than growing.

const MARGIN := 24.0

var capacity: int = 0
var count: int = 0
var positions := PackedVector2Array()
var velocities := PackedVector2Array()
## Spawns refused because the pool was full (the perf probe reads it).
var refused: int = 0
var bounds := Rect2()


func _init(cap: int, field_size: Vector2) -> void:
	capacity = maxi(cap, 1)
	positions.resize(capacity)
	velocities.resize(capacity)
	bounds = Rect2(Vector2.ZERO, field_size).grow(MARGIN)


## Adds one bullet; false if the pool is full.
func spawn(at: Vector2, velocity: Vector2) -> bool:
	if count >= capacity:
		refused += 1
		return false
	positions[count] = at
	velocities[count] = velocity
	count += 1
	return true


## Moves every bullet and culls those that left the field.
func step(delta: float) -> void:
	var i: int = 0
	while i < count:
		var at: Vector2 = positions[i] + velocities[i] * delta
		if bounds.has_point(at):
			positions[i] = at
			i += 1
		else:
			remove(i)


func remove(i: int) -> void:
	count -= 1
	positions[i] = positions[count]
	velocities[i] = velocities[count]


## The first bullet within `radius` of `centre` (bullet size included in
## `radius`), or -1.
func first_within(centre: Vector2, radius: float) -> int:
	var r_sq: float = radius * radius
	for i: int in count:
		if positions[i].distance_squared_to(centre) <= r_sq:
			return i
	return -1


## Removes every bullet; returns how many there were.
func clear() -> int:
	var was: int = count
	count = 0
	return was
