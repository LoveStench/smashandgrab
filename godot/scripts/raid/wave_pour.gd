class_name WavePour
extends RefCounted
## The bodies of a wave that are still to come (DESIGN §5, Draft 66). They come
## as loose packs, each with a front runner and a tail, and a pack with less far
## to walk waits, so that every side of a shape lands together.

## Spots this much further than a way's nearest may be used (pixels).
const SLACK := 192.0
## The last of a pack comes this long after its front runner (seconds).
const TAIL := 0.9
## How far from its anchor a body goes when its own spot is in a wall.
const TIGHT := 8.0

## The shape its bodies come in, kept until another is laid.
var shape: WaveShape

var _due := PackedFloat32Array()
var _way := PackedInt32Array()
var _anchor := PackedVector2Array()
var _spread := PackedFloat32Array()
var _ways: Array[WaveWay] = []
var _rng: RandomNumberGenerator
var _longest_wait: float = 2.5


func _init(rng: RandomNumberGenerator, longest_wait: float) -> void:
	_rng = rng
	_longest_wait = longest_wait


## Lays `size` bodies of `of` over `ways`, the first `after` seconds from
## now. `speed` is how fast they walk (pixels a second).
func lay(of: WaveShape, size: int, ways: Array[WaveWay], speed: float, after: float) -> void:
	if ways.is_empty() or size <= 0:
		return
	shape = of
	var furthest: float = 0.0
	for way: WaveWay in ways:
		furthest = maxf(furthest, way.walk)
	var shares: PackedInt32Array = split(size, ways.size())
	for k: int in ways.size():
		_ways.append(ways[k])
		_lay_way(shares[k], _ways.size() - 1, furthest, speed, after)


## `size` in `parts` uneven shares.
func split(size: int, parts: int) -> PackedInt32Array:
	var weights := PackedFloat32Array()
	var total: float = 0.0
	for k: int in parts:
		weights.append(_rng.randf_range(0.7, 1.3))
		total += weights[k]
	var shares := PackedInt32Array()
	var left: int = size
	for k: int in parts:
		var share: int = left if k == parts - 1 else mini(roundi(size * weights[k] / total), left)
		shares.append(share)
		left -= share
	return shares


func _lay_way(size: int, way_index: int, furthest: float, speed: float, after: float) -> void:
	var way: WaveWay = _ways[way_index]
	var close: PackedInt32Array = way.close_spots(SLACK)
	var spot: int = close[_rng.randi_range(0, close.size() - 1)]
	var left: int = size
	while left > 0:
		var pack: int = mini(left, _rng.randi_range(shape.pack_low, shape.pack_high))
		if not shape.one_spot:
			spot = close[_rng.randi_range(0, close.size() - 1)]
		var early: float = clampf((furthest - way.walks[spot]) / speed, 0.0, _longest_wait)
		var along: float = float(size - left) / size * shape.trail_seconds
		for k: int in pack:
			var late: float = 0.0 if k == 0 else _rng.randf() * _rng.randf() * TAIL
			_due.append(after + early + along + late)
			_way.append(way_index)
			_anchor.append(way.spots[spot])
			_spread.append(shape.spread)
		left -= pack


func size() -> int:
	return _due.size()


func clear() -> void:
	_due.clear()
	_way.clear()
	_anchor.clear()
	_spread.clear()
	_ways.clear()


## Where the bodies due this tick appear: never in `view` (cells), so INF for
## one whose whole way has come into sight.
func tick(delta: float, grid: RoomGrid, view: Rect2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: int in range(_due.size() - 1, -1, -1):
		_due[k] -= delta
		if _due[k] > 0.0:
			continue
		out.append(_place(k, grid, view))
		_drop(k)
	if _due.is_empty():
		_ways.clear()
	return out


func _place(k: int, grid: RoomGrid, view: Rect2i) -> Vector2:
	var anchor: Vector2 = _anchor[k]
	if view.has_point(RoomGrid.world_to_cell(anchor)):
		anchor = _hidden_spot(_ways[_way[k]], view)
		if anchor == Vector2.INF:
			return anchor
	var at: Vector2 = anchor + _scatter() * _spread[k]
	var cell: Vector2i = RoomGrid.world_to_cell(at)
	if grid.is_clear(cell) and not view.has_point(cell) and grid.line_clear(anchor, at):
		return at
	return anchor + _scatter() * TIGHT


## A loose clump: thick in the middle, thin at the edge.
func _scatter() -> Vector2:
	return Vector2(_bell(), _bell())


func _bell() -> float:
	return (_rng.randf() + _rng.randf() + _rng.randf() - 1.5) * 0.8


static func _hidden_spot(way: WaveWay, view: Rect2i) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_walk: float = INF
	for k: int in way.spots.size():
		if way.walks[k] < best_walk and not view.has_point(RoomGrid.world_to_cell(way.spots[k])):
			best = way.spots[k]
			best_walk = way.walks[k]
	return best


func _drop(k: int) -> void:
	var last: int = _due.size() - 1
	_due[k] = _due[last]
	_way[k] = _way[last]
	_anchor[k] = _anchor[last]
	_spread[k] = _spread[last]
	_due.resize(last)
	_way.resize(last)
	_anchor.resize(last)
	_spread.resize(last)
