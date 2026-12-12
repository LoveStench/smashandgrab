class_name ThreatMeter
extends RefCounted
## The threat thermometer (0-100). Kills fill it by the enemy's weight. Past
## `warning_at` it warns once; past `angered_at` the horde is angered.
## Draft 39 (owner): the angered horde is a wave to beat, not a timer. It
## takes `horde_size` kills to calm, however long that is; then threat is back
## at `floor_value` (the hulk's base threat) and locked for `cool_seconds`.
## `peak` keeps the highest threat reached: loot quality follows it, so
## beating the horde never costs loot. When it is quiet the meter can also
## drain at `drain_rate` (0 today).

const FULL := 100.0

var value: float = 0.0
## The highest threat this raid (loot quality follows it).
var peak: float = 0.0
var angered_at: float = 90.0
var warning_at: float = 75.0
## The lowest the meter drains to (the hulk's base threat).
var floor_value: float = 0.0
var quiet_seconds: float = 4.0
var drain_rate: float = 0.0
## Kills it takes to beat an angered horde, and how many are left now.
var horde_size: int = 250
var horde_left: int = 0
## Seconds threat stays locked after a horde is beaten, and those left now.
var cool_seconds: float = 20.0
var cool_left: float = 0.0
## Hordes beaten this raid.
var beaten: int = 0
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
	peak = value
	floor_value = value
	angered_at = angered_line
	warning_at = warning_line


## Adds kill or scream threat (ignored while angered or cooling off) and
## resets the quiet clock.
func add(points: float) -> void:
	if points <= 0.0 or _angered or is_cooling():
		return
	_quiet = 0.0
	var before: float = value
	value = minf(value + points, FULL)
	peak = maxf(peak, value)
	if before < warning_at and value >= warning_at:
		just_warned = true
	if before < angered_at and value >= angered_at:
		just_angered = true
		_angered = true
		horde_left = maxi(horde_size, 1)


## A kill while the horde is angered. True if it was the one that beat it.
func horde_kill() -> bool:
	if not _angered:
		return false
	horde_left -= 1
	if horde_left > 0:
		return false
	_angered = false
	just_calmed = true
	beaten += 1
	value = floor_value
	cool_left = cool_seconds
	_quiet = 0.0
	return true


## Runs the cool-off, and drains the meter after the quiet delay.
func tick(delta: float) -> void:
	if _angered:
		return
	if is_cooling():
		cool_left = maxf(cool_left - delta, 0.0)
		return
	_quiet += delta
	if _quiet >= quiet_seconds:
		_drain(drain_rate * delta)


func is_angered() -> bool:
	return _angered


func is_cooling() -> bool:
	return cool_left > 0.0


## The meter's fill (0-1): the horde left to kill while angered, else threat.
func fraction() -> float:
	if _angered:
		return clampf(float(horde_left) / maxi(horde_size, 1), 0.0, 1.0)
	return value / FULL


func _drain(amount: float) -> void:
	if amount > 0.0:
		value = maxf(value - amount, minf(floor_value, value))
