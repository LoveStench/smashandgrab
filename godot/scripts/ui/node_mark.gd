class_name NodeMark
extends Control
## An upgrade's diamond in the UPGRADES list: filled once owned, an outline
## until then, and bigger for the big ones.

const SMALL := 5.0
const BIG := 8.0

var owned: bool = false
var big: bool = false


static func make(is_owned: bool, is_big: bool) -> NodeMark:
	var mark := NodeMark.new()
	mark.owned = is_owned
	mark.big = is_big
	mark.custom_minimum_size = Vector2(20, 18)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark


func _draw() -> void:
	var reach: float = BIG if big else SMALL
	var at := Vector2(10, 9)
	var points := PackedVector2Array(
		[
			at + Vector2(0, -reach),
			at + Vector2(reach, 0),
			at + Vector2(0, reach),
			at + Vector2(-reach, 0),
		]
	)
	if owned:
		draw_colored_polygon(points, UiStyle.PAPER)
		return
	points.append(points[0])
	draw_polyline(points, UiStyle.PAPER, 1.0)
