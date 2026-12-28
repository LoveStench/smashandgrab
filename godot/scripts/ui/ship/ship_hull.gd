class_name ShipHull
extends Control
## The mothership from the side, behind its rooms (Draft 69): one dark hull with
## two engines at the back. Drawn once.

## The hull in shares of the size: the tail is cut, the nose is a wedge.
const OUTLINE: Array[Vector2] = [
	Vector2(0.013, 0.11),
	Vector2(0.038, 0.0),
	Vector2(0.73, 0.0),
	Vector2(0.94, 0.23),
	Vector2(0.988, 0.42),
	Vector2(0.988, 0.58),
	Vector2(0.94, 0.77),
	Vector2(0.73, 1.0),
	Vector2(0.038, 1.0),
	Vector2(0.013, 0.89),
]
const ENGINES: Array[float] = [0.2, 0.62]
const ENGINE := Vector2(12, 38)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for share: float in ENGINES:
		draw_rect(Rect2(Vector2(0, roundf(size.y * share)), ENGINE), UiStyle.SEAM)
	var hull := PackedVector2Array()
	for point: Vector2 in OUTLINE:
		hull.append((point * size).round())
	draw_colored_polygon(hull, UiStyle.SHADOW)
	hull.append(hull[0])
	draw_polyline(hull, UiStyle.SEAM, 2.0)
