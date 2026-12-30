class_name EntrySequence
extends RefCounted
## The launch's beats (DESIGN §2-§3, Draft 50): clear of the
## barrel, the flight with the hulk growing ahead, "PREPARE FOR INSERTION" as the ship
## goes into overdrive, the hull plating rushing up, the impact. Every beat
## is timed; there is no input and nothing to wait for.

enum Phase {
	CLEAR,
	FLIGHT,
	WARNING,
	RUSH,
	IMPACT,
	DONE,
}

## How long the afterburners' kick shakes the view.
const KICK_SECONDS := 0.2

var def: EntryDef
var phase: Phase = Phase.CLEAR
## Seconds spent in the current phase.
var time_in: float = 0.0
## Seconds since the launch.
var elapsed: float = 0.0


func _init(entry_def: EntryDef) -> void:
	def = entry_def


## Moves the clock on. True if the phase changed (at most one change per
## call; the time left over is dropped, so each beat is seen).
func advance(delta: float) -> bool:
	if phase == Phase.DONE:
		return false
	time_in += delta
	elapsed += delta
	if time_in >= length(phase):
		phase = (phase + 1) as Phase
		time_in = 0.0
		return true
	return false


func is_done() -> bool:
	return phase == Phase.DONE


## How far through the current phase, 0 to 1 (1 once done).
func progress() -> float:
	var span: float = length(phase)
	return clampf(time_in / span, 0.0, 1.0) if span > 0.0 else 1.0


## How far along the way to the hull, 0 as the ship leaves the cannon to 1 as it
## hits. Runs on through the flight, the overdrive and the rush without a break,
## so whatever grows with it moves as one shot (Draft 90).
func approach() -> float:
	var gone: float = time_in
	match phase:
		Phase.CLEAR:
			return 0.0
		Phase.WARNING:
			gone += def.flight_seconds
		Phase.RUSH:
			gone += def.flight_seconds + def.warning_seconds
		Phase.IMPACT, Phase.DONE:
			return 1.0
	return minf(gone / (def.flight_seconds + def.warning_seconds + def.rush_seconds), 1.0)


## Seconds since the afterburners caught, at the start of the overdrive (Draft 91).
func boost_seconds() -> float:
	match phase:
		Phase.WARNING:
			return time_in
		Phase.RUSH:
			return def.warning_seconds + time_in
		Phase.IMPACT, Phase.DONE:
			return def.warning_seconds + def.rush_seconds
	return 0.0


## How far from there to the hull, 0 to 1.
func boost() -> float:
	return minf(boost_seconds() / (def.warning_seconds + def.rush_seconds), 1.0)


## The share of approach() before they catch.
func cruise_share() -> float:
	return def.flight_seconds / (def.flight_seconds + def.warning_seconds + def.rush_seconds)


## A phase's length in seconds (0 for DONE).
func length(of: Phase) -> float:
	match of:
		Phase.CLEAR:
			return def.clear_seconds
		Phase.FLIGHT:
			return def.flight_seconds
		Phase.WARNING:
			return def.warning_seconds
		Phase.RUSH:
			return def.rush_seconds
		Phase.IMPACT:
			return def.impact_seconds
	return 0.0


## True in the hit-stop at the start of the impact.
func frozen() -> bool:
	return phase == Phase.IMPACT and time_in < def.freeze_seconds


## Shake strength now in screen pixels: builds through the flight, holds
## through the overdrive and rush, and peaks then fades over the impact.
func shake() -> float:
	match phase:
		Phase.FLIGHT:
			return def.flight_shake * progress() * progress()
		Phase.WARNING:
			var kick: float = 1.0 - minf(time_in / KICK_SECONDS, 1.0)
			var steady: float = lerpf(def.flight_shake, def.rush_shake, progress())
			return maxf(steady, def.burn_shake * kick)
		Phase.RUSH:
			return def.rush_shake
		Phase.IMPACT:
			if frozen():
				return 0.0
			var left: float = 1.0 - progress()
			return def.impact_shake * left * left
	return 0.0
