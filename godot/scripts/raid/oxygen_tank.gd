class_name OxygenTank
extends RefCounted
## The raid's oxygen: a fixed countdown. Below the low line it warns once; at
## zero it deals damage over time in one-second pulses (each pulse is one
## hit with one cue), healable at a cost later, with stims. Draft 37: it
## calls out at 50%, 25% and 10% of the tank and counts the last ten seconds,
## and destroying a nest adds air.

const CALLOUTS: Array[int] = [50, 25, 10]
const COUNT_FROM := 10

var seconds_left: float = 0.0
## A full tank: what the bar and the callouts measure against.
var capacity: float = 0.0
var low_seconds: float = 60.0
var damage_per_second: float = 4.0
## How many seconds of air each second takes (a leak, Draft 68).
var rate: float = 1.0
## True on the tick oxygen dropped below the low line / ran out (caller clears).
var just_low: bool = false
var just_out: bool = false
## The callout percentage just passed, and the whole second (10 to 1) the
## final countdown just reached; 0 for none (caller clears).
var just_called: int = 0
var just_counted: int = 0

var _out_time: float = 0.0


func _init(seconds: float, low: float, dps: float) -> void:
	seconds_left = maxf(seconds, 0.0)
	capacity = seconds_left
	low_seconds = low
	damage_per_second = dps


## Advances the countdown; returns damage to deal this tick (a whole
## second's worth on each second spent out of oxygen, otherwise zero).
func tick(delta: float) -> float:
	if seconds_left <= 0.0:
		_out_time += delta
		if _out_time < 1.0:
			return 0.0
		_out_time -= 1.0
		return damage_per_second
	var before: float = seconds_left
	seconds_left = maxf(seconds_left - delta * rate, 0.0)
	if before > low_seconds and seconds_left <= low_seconds:
		just_low = true
	if seconds_left <= 0.0:
		just_out = true
	_call_out(before)
	return 0.0


## Adds air, up to a full tank. Returns the seconds added.
func add(seconds: float) -> float:
	var before: float = seconds_left
	seconds_left = clampf(seconds_left + seconds, before, maxf(capacity, before))
	if seconds_left > 0.0:
		_out_time = 0.0
	return seconds_left - before


## A bigger tank (the oxygen buff): full by the same amount, with the low
## line at the same share.
func enlarge(seconds: float) -> void:
	if capacity > 0.0:
		low_seconds *= (capacity + seconds) / capacity
	capacity += seconds
	seconds_left += seconds


func fraction() -> float:
	return clampf(seconds_left / capacity, 0.0, 1.0) if capacity > 0.0 else 0.0


func is_low() -> bool:
	return seconds_left <= low_seconds


func is_out() -> bool:
	return seconds_left <= 0.0


func _call_out(before: float) -> void:
	for percent: int in CALLOUTS:
		var line: float = capacity * percent / 100.0
		if before > line and seconds_left <= line:
			just_called = percent
	var whole: int = ceili(seconds_left)
	if whole != ceili(before) and whole >= 1 and whole <= COUNT_FROM:
		just_counted = whole
