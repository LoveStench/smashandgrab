class_name WeaponWheel
extends RefCounted
## The mouse wheel as a weapon switch (Draft 51): the first tick of a spin
## counts and the rest are ignored until the wheel has been still for a
## moment, so one flick is always one switch.

var still_seconds: float = 0.2

var _busy: float = 0.0
var _pending: int = 0


func _init(still: float = 0.2) -> void:
	still_seconds = still


## One tick of the wheel: `step` is 1 for the next weapon, -1 for the one before.
func turn(step: int) -> void:
	if _busy <= 0.0:
		_pending = step
	_busy = still_seconds


## Advances the clock; returns the switch asked for since the last call (0 for none).
func tick(delta: float) -> int:
	_busy = maxf(_busy - delta, 0.0)
	var step: int = _pending
	_pending = 0
	return step
