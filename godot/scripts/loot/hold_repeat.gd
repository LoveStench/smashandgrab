class_name HoldRepeat
extends RefCounted
## Hold to do it again: once on the press, then after a delay and every interval
## while held (vending machines, and the shops' basic parts).

var _held: float = -1.0
var _next: float = 0.0


## Steps the timer. True on each tick the action should happen.
func step(held: bool, delta: float, delay: float, interval: float) -> bool:
	if not held:
		_held = -1.0
		return false
	if _held < 0.0:
		_held = 0.0
		_next = delay
		return true
	_held += delta
	if _held + 0.0001 < _next:
		return false
	_next += interval
	return true
