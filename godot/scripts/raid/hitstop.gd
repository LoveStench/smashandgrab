class_name Hitstop
extends RefCounted
## Freezes the simulation for a moment on impactful hits. A request is ignored
## if one started less than min_interval ago, so a stream of kills cannot
## stall the game; a longer request extends a freeze already running.

var remaining: float = 0.0

var _since_start: float = INF


## Asks for a freeze of `seconds`. Returns true if it was granted.
func request(seconds: float, min_interval: float) -> bool:
	if seconds <= 0.0:
		return false
	if remaining > 0.0:
		remaining = maxf(remaining, seconds)
		return true
	if _since_start < min_interval:
		return false
	remaining = seconds
	_since_start = 0.0
	return true


## Advances time by one step. Returns true if this step is frozen. A leftover
## under half a step is dropped, so 0.017 s at 60 ticks freezes one tick.
func tick(delta: float) -> bool:
	_since_start += delta
	if remaining < delta * 0.5:
		remaining = 0.0
		return false
	remaining = maxf(remaining - delta, 0.0)
	return true
