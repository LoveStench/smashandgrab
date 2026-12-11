class_name ThreatMeter
extends RefCounted
## The threat thermometer (0-100). Kills fill it by the enemy's weight. Past
## `warning_at` it warns once; past `angered_at` the horde is angered.
## Draft 28 (owner, Stage 4 playtest): it drains when it is quiet. After
## `quiet_seconds` with nothing added it drains at `drain_rate` per second,
## never below `floor_value` (the hulk's base threat). Once angered, the
## state holds while the meter drains at `angered_drain_rate` whatever you
## kill (kills add nothing, or the pouring horde would keep it up for good);
## it calms when the meter is back at the floor. Rates of 0 turn draining off.

const FULL := 100.0

var value: float = 0.0
var angered_at: float = 90.0
var warning_at: float = 75.0
## The lowest the meter drains to (the hulk's base threat).
var floor_value: float = 0.0
var quiet_seconds: float = 4.0
var drain_rate: float = 0.0
var angered_drain_rate: float = 0.0
## True on the tick the meter crossed the warning line (caller clears).
var just_warned: bool = false
## True on the tick the meter crossed into the angered state (caller clears).
var just_angered: bool = false
## True on the tick an angered horde calmed (caller clears).
var just_calmed: bool = false

var _angered: bool = false
var _quiet: float = 0.0


func _init(start: float, angered_line: float, warning_line: float = 75.0) -> void:
	value = clampf(start, 0.0, FULL)
	floor_value = value
	angered_at = angered_line
	warning_at = warning_line


## Adds kill or scream threat (ignored while angered) and resets the quiet clock.
func add(points: float) -> void:
	if points <= 0.0 or _angered:
		return
	_quiet = 0.0
	var before: float = value
	value = minf(value + points, FULL)
	if before < warning_at and value >= warning_at:
		just_warned = true
	if before < angered_at and value >= angered_at:
		just_angered = true
		_angered = true


## Drains the meter: steadily while angered, after the quiet delay otherwise.
func tick(delta: float) -> void:
	if _angered:
		_drain(angered_drain_rate * delta)
		if value <= floor_value:
			_angered = false
			just_calmed = true
		return
	_quiet += delta
	if _quiet >= quiet_seconds:
		_drain(drain_rate * delta)


func is_angered() -> bool:
	return _angered


func fraction() -> float:
	return value / FULL


func _drain(amount: float) -> void:
	if amount > 0.0:
		value = maxf(value - amount, minf(floor_value, value))
