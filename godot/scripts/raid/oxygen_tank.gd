class_name OxygenTank
extends RefCounted
## The raid's oxygen: a fixed countdown. Below the low line it warns once; at
## zero it deals damage over time (healable at a cost later, with stims).

var seconds_left: float = 0.0
var low_seconds: float = 60.0
var damage_per_second: float = 4.0
## True on the tick oxygen dropped below the low line / ran out (caller clears).
var just_low: bool = false
var just_out: bool = false


func _init(seconds: float, low: float, dps: float) -> void:
	seconds_left = maxf(seconds, 0.0)
	low_seconds = low
	damage_per_second = dps


## Advances the countdown; returns damage to deal this tick.
func tick(delta: float) -> float:
	if seconds_left <= 0.0:
		return damage_per_second * delta
	var before: float = seconds_left
	seconds_left = maxf(seconds_left - delta, 0.0)
	if before > low_seconds and seconds_left <= low_seconds:
		just_low = true
	if seconds_left <= 0.0:
		just_out = true
	return 0.0


func is_low() -> bool:
	return seconds_left <= low_seconds


func is_out() -> bool:
	return seconds_left <= 0.0
