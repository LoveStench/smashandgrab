class_name EntrySequence
extends RefCounted
## The launch-to-raid sequence (DESIGN §2, Draft 28; D8, Draft 34): the
## cannon's flash, fast flight, the shmup, then the insertion: "PREPARE FOR
## INSERTION", the hull wall rushing up, the impact. The shmup lasts until
## the run says it is over (its clock ran out, or it was skipped). Quitting
## from the pause menu jumps straight to DONE.

enum Phase {
	FLASH,
	FLIGHT,
	SHMUP,
	WARNING,
	RUSH,
	IMPACT,
	DONE,
}

var def: EntryDef
var phase: Phase = Phase.FLASH
## Seconds spent in the current phase.
var time_in: float = 0.0


func _init(entry_def: EntryDef) -> void:
	def = entry_def


## Moves the clock on; `shmup_over` ends the shmup phase. True if the phase
## changed (at most one change per call).
func advance(delta: float, shmup_over: bool) -> bool:
	if phase == Phase.DONE:
		return false
	time_in += delta
	if phase == Phase.SHMUP:
		return _go(Phase.WARNING) if shmup_over else false
	if time_in >= length(phase):
		return _go((phase + 1) as Phase)
	return false


## Straight to DONE (quit from the pause menu).
func finish() -> void:
	_go(Phase.DONE)


func is_done() -> bool:
	return phase == Phase.DONE


## How far through the current phase, 0 to 1 (0 for the shmup).
func progress() -> float:
	var span: float = length(phase)
	return clampf(time_in / span, 0.0, 1.0) if span > 0.0 else 0.0


## A timed phase's length in seconds (0 for the shmup and DONE).
func length(of: Phase) -> float:
	match of:
		Phase.FLASH:
			return def.flash_seconds
		Phase.FLIGHT:
			return def.flight_seconds
		Phase.WARNING:
			return def.warning_seconds
		Phase.RUSH:
			return def.rush_seconds
		Phase.IMPACT:
			return def.impact_seconds
	return 0.0


func _go(to_phase: Phase) -> bool:
	phase = to_phase
	time_in = 0.0
	return true
