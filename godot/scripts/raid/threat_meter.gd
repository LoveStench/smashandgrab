class_name ThreatMeter
extends RefCounted
## The threat thermometer (0-100). Kills fill it by the enemy's weight; it
## never decays. Past `warning_at` it warns once; past `angered_at` the horde
## is angered (sudden death).

const FULL := 100.0

var value: float = 0.0
var angered_at: float = 90.0
var warning_at: float = 75.0
## True on the tick the meter crossed the warning line (caller clears).
var just_warned: bool = false
## True on the tick the meter crossed into the angered state (caller clears).
var just_angered: bool = false


func _init(start: float, angered_line: float, warning_line: float = 75.0) -> void:
	value = clampf(start, 0.0, FULL)
	angered_at = angered_line
	warning_at = warning_line


func add(points: float) -> void:
	if points <= 0.0:
		return
	var before: float = value
	value = minf(value + points, FULL)
	if before < warning_at and value >= warning_at:
		just_warned = true
	if before < angered_at and value >= angered_at:
		just_angered = true


func is_angered() -> bool:
	return value >= angered_at


func fraction() -> float:
	return value / FULL
