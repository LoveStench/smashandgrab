class_name WaveWay
extends RefCounted
## One way into the fight: the places off screen whose path comes at the
## player from the same side (found by WaveRoutes).

## Where the path comes from, seen from the player (radians).
var angle: float = 0.0
## Spawn places, and how far each has to walk (pixels).
var spots := PackedVector2Array()
var walks := PackedFloat32Array()
## The shortest of the walks.
var walk: float = INF


func add(at: Vector2, distance: float) -> void:
	spots.append(at)
	walks.append(distance)
	walk = minf(walk, distance)


## The spot with the shortest walk.
func nearest() -> Vector2:
	var k: int = walks.find(walk)
	return spots[k] if k >= 0 else Vector2.INF


## Indices of the spots no more than `slack` pixels further than the nearest.
func close_spots(slack: float) -> PackedInt32Array:
	var picks := PackedInt32Array()
	for k: int in spots.size():
		if walks[k] <= walk + slack:
			picks.append(k)
	return picks
