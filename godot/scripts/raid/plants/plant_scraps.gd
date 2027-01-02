class_name PlantScraps
extends Node2D
## Bits of leaf that fly off as plants are cut (Draft 110, on art_plants). Looks
## only; the oldest make way once there are too many.

const SHEET := preload("res://assets/art/raid/plants.png")
## The scraps lie in a row under the plants.
const ROW := 64.0
const SIZE := 16.0
const LOOKS := 6
const EACH := 5
const MOST := 160
const SPEED := 150.0
const DRAG := 3.5
const SECONDS := 0.55

var _at := PackedVector2Array()
var _way := PackedVector2Array()
var _left := PackedFloat32Array()
var _look := PackedByteArray()
var _next: int = 0


func burst(places: PackedVector2Array) -> void:
	for at: Vector2 in places:
		for k: int in EACH:
			if _at.size() >= MOST:
				_drop(0)
			_next += 1
			var way := Vector2.from_angle(_next * 2.39996)
			_at.append(at + way * 8.0 - Vector2(0, 12))
			_way.append(way * SPEED * (0.5 + 0.5 * fposmod(_next * 0.618, 1.0)))
			_left.append(SECONDS)
			_look.append(_next % LOOKS)


func count() -> int:
	return _at.size()


func _process(delta: float) -> void:
	if _at.is_empty():
		return
	for k: int in range(_at.size() - 1, -1, -1):
		_left[k] -= delta
		if _left[k] <= 0.0:
			_drop(k)
			continue
		_way[k] = _way[k] * maxf(0.0, 1.0 - DRAG * delta) + Vector2(0, 90) * delta
		_at[k] += _way[k] * delta
	queue_redraw()


func _drop(k: int) -> void:
	_at.remove_at(k)
	_way.remove_at(k)
	_left.remove_at(k)
	_look.remove_at(k)


func _draw() -> void:
	for k: int in _at.size():
		var from := Rect2(_look[k] * SIZE, ROW, SIZE, SIZE)
		var fade: float = clampf(_left[k] / (SECONDS * 0.4), 0.0, 1.0)
		var box := Rect2((_at[k] - Vector2.ONE * SIZE * 0.5).round(), Vector2.ONE * SIZE)
		draw_texture_rect_region(SHEET, box, from, Color(1, 1, 1, fade))
