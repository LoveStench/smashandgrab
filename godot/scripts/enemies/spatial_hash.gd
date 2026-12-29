class_name SpatialHash
extends RefCounted
## Bucket index over a set of points, rebuilt each tick. Each point gets a key
## (bucket << 20 | index) and the keys are sorted natively, so a rebuild costs
## O(n log n) in the number of points and nothing per map cell: it scales to
## large procgen levels. A query binary-searches each touched bucket.
## Supports up to 1,048,575 points (20 index bits).

const INDEX_BITS := 20
const INDEX_MASK := (1 << INDEX_BITS) - 1

var cell_size: float = 32.0
var _cols: int = 1
var _rows: int = 1
var _keys := PackedInt64Array()


func _init(area: Vector2, bucket_size: float = 32.0) -> void:
	cell_size = bucket_size
	_cols = maxi(1, ceili(area.x / cell_size))
	_rows = maxi(1, ceili(area.y / cell_size))


func rebuild(positions: PackedVector2Array, count: int) -> void:
	_keys.resize(count)
	var inv: float = 1.0 / cell_size
	for i: int in count:
		var p: Vector2 = positions[i]
		var x: int = clampi(int(p.x * inv), 0, _cols - 1)
		var y: int = clampi(int(p.y * inv), 0, _rows - 1)
		_keys[i] = ((y * _cols + x) << INDEX_BITS) | i
	_keys.sort()


## The same for only the points in `chosen` (indices into `positions`).
func rebuild_some(positions: PackedVector2Array, chosen: PackedInt32Array) -> void:
	_keys.resize(chosen.size())
	var inv: float = 1.0 / cell_size
	for k: int in chosen.size():
		var p: Vector2 = positions[chosen[k]]
		var x: int = clampi(int(p.x * inv), 0, _cols - 1)
		var y: int = clampi(int(p.y * inv), 0, _rows - 1)
		_keys[k] = ((y * _cols + x) << INDEX_BITS) | chosen[k]
	_keys.sort()


## Appends to `out` the indices of every item in buckets touching the circle.
## Callers check exact distance themselves.
func query(center: Vector2, radius: float, out: PackedInt32Array) -> void:
	var inv: float = 1.0 / cell_size
	var x0: int = clampi(int((center.x - radius) * inv), 0, _cols - 1)
	var x1: int = clampi(int((center.x + radius) * inv), 0, _cols - 1)
	var y0: int = clampi(int((center.y - radius) * inv), 0, _rows - 1)
	var y1: int = clampi(int((center.y + radius) * inv), 0, _rows - 1)
	var size: int = _keys.size()
	for y: int in range(y0, y1 + 1):
		# Buckets in one row are contiguous, so one search covers x0..x1.
		var first: int = (y * _cols + x0) << INDEX_BITS
		var end: int = (y * _cols + x1 + 1) << INDEX_BITS
		var k: int = _keys.bsearch(first)
		while k < size and _keys[k] < end:
			out.append(_keys[k] & INDEX_MASK)
			k += 1
