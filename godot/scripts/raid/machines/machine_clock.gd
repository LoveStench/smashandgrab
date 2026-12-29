class_name MachineClock
extends RefCounted
## Where a machine is in its beat: quiet, then the warning, then on. Worked out
## from the raid's seconds alone, so it can never drift. Pure.

enum State {
	QUIET,
	TELL,
	ON,
}

var period: float
var tell: float
var on: float
var offset: float

var state: State = State.QUIET
## Seconds since this state began, and how far through it (0 to 1).
var since: float = 0.0
var progress: float = 0.0
## Which beat this is, from 0. The hauler goes the other way every beat.
var beat: int = 0


func _init(period_s: float, tell_s: float, on_s: float, offset_s: float = 0.0) -> void:
	period = period_s
	on = on_s
	tell = tell_s
	offset = offset_s
	at(0.0)


## Sets everything for `seconds` into the raid. True if the state is a new one.
func at(seconds: float) -> bool:
	var was: Vector2i = Vector2i(beat, state)
	beat = floori((seconds + offset) / period)
	var phase: float = fposmod(seconds + offset, period)
	var quiet: float = period - tell - on
	var starts: Array[float] = [0.0, quiet, quiet + tell]
	var lengths: Array[float] = [quiet, tell, on]
	state = State.QUIET
	if phase >= starts[State.ON]:
		state = State.ON
	elif phase >= starts[State.TELL]:
		state = State.TELL
	since = phase - starts[state]
	progress = clampf(since / maxf(lengths[state], 0.001), 0.0, 1.0)
	return was != Vector2i(beat, state)
