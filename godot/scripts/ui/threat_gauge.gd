class_name ThreatGauge
extends Control
## The threat thermometer (in-house, art bible ui_threat_thermometer): a
## vertical tube filling from the bottom, the angered line marked in the
## warning colour, the fill turning warning-amber past the warning line.
## While the horde is angered it is red and shows how much of the horde is
## left; after that it is blue while threat is locked (Draft 39). A gold notch
## marks the highest threat reached, which sets loot quality.

const TUBE := Color(0, 0, 0, 0.55)
const TUBE_EDGE := Color("8a8f9a")
const FILL := Color("d8dce6")
const COOLING := Color("5b8fc7")
const PEAK := Color("ffcc33")

var fraction: float = 0.0
var warning_fraction: float = 0.75
var angered_fraction: float = 0.9
var peak_fraction: float = 0.0
var angered: bool = false
var cooling: bool = false


func show_threat(meter: ThreatMeter) -> void:
	set_threat(
		meter.fraction(),
		meter.warning_at / ThreatMeter.FULL,
		meter.angered_at / ThreatMeter.FULL,
		meter.is_angered(),
	)
	cooling = meter.is_cooling()
	peak_fraction = meter.peak / ThreatMeter.FULL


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
	if angered:
		return RaidPalette.VIGNETTE
	if cooling:
		return COOLING
	if fraction >= angered_fraction:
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
	_draw_peak(inner.end.y - inner.size.y * peak_fraction)


## A gold arrowhead on the left edge at the highest threat reached.
func _draw_peak(y: float) -> void:
	var tip := Vector2(1, y)
	var points := PackedVector2Array([tip, tip + Vector2(-8, -5), tip + Vector2(-8, 5)])
	draw_colored_polygon(points, PEAK)
