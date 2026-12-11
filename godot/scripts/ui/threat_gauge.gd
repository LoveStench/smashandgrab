class_name ThreatGauge
extends Control
## The threat thermometer (in-house, art bible ui_threat_thermometer): a
## vertical tube filling from the bottom, the angered line marked in the
## warning colour, the fill turning warning-amber past the warning line and
## red while the horde is angered, staying red as it drains until it calms
## (Draft 29).

const TUBE := Color(0, 0, 0, 0.55)
const TUBE_EDGE := Color("8a8f9a")
const FILL := Color("d8dce6")

var fraction: float = 0.0
var warning_fraction: float = 0.75
var angered_fraction: float = 0.9
var angered: bool = false


func set_threat(
	value: float,
	warning: float,
	angered_line: float,
	is_angered: bool = false,
) -> void:
	fraction = clampf(value, 0.0, 1.0)
	angered = is_angered
	warning_fraction = warning
	angered_fraction = angered_line
	queue_redraw()


func fill_colour() -> Color:
	if angered or fraction >= angered_fraction:
		return RaidPalette.VIGNETTE
	if fraction >= warning_fraction:
		return RaidPalette.THREAT_WARNING
	return FILL


func _draw() -> void:
	var tube := Rect2(Vector2.ZERO, size)
	draw_rect(tube, TUBE)
	var inner: Rect2 = tube.grow(-2)
	var height: float = inner.size.y * fraction
	draw_rect(Rect2(inner.position.x, inner.end.y - height, inner.size.x, height), fill_colour())
	var line_y: float = inner.end.y - inner.size.y * angered_fraction
	draw_line(Vector2(-3, line_y), Vector2(size.x + 3, line_y), RaidPalette.THREAT_WARNING, 2.0)
	draw_rect(tube, TUBE_EDGE, false, 1.0)
