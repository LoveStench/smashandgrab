class_name ThreatMeter
extends RefCounted
## The threat thermometer (0-100). Kills fill it by the enemy's weight; it
## never decays. Past `angered_at` the horde is angered (sudden death).

const FULL := 100.0

var value: float = 0.0
var angered_at: float = 90.0
## True on the tick the meter crossed into the angered state (caller clears).
var just_angered: bool = false


func _init(start: float, angered_line: float) -> void:
	value = clampf(start, 0.0, FULL)
	angered_at = angered_line


func add(points: float) -> void:
	if points <= 0.0:
		return
	var was_angered: bool = is_angered()
	value = minf(value + points, FULL)
	if not was_angered and is_angered():
		just_angered = true


func is_angered() -> bool:
	return value >= angered_at


func fraction() -> float:
	return value / FULL
