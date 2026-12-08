class_name Footfalls
extends RefCounted
## Heavy creatures thump as they walk: every STEP_SECONDS, one footfall per
## awake creature of the given type inside the view (the cue throttle caps
## the voices).

const STEP_SECONDS := 0.55

var _timer: float = 0.0


func tick(delta: float, swarm: SwarmSim, type: int, view: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	_timer += delta
	if _timer < STEP_SECONDS:
		return out
	_timer -= STEP_SECONDS
	for i: int in swarm.count:
		if swarm.types[i] == type and swarm.awake[i] == 1 and view.has_point(swarm.positions[i]):
			out.append(swarm.positions[i])
	return out
