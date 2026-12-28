class_name WaveClock
extends RefCounted
## The beat of the horde (DESIGN §5, Draft 66): a warning, the fight, a breath,
## and round again for as long as threat is high enough. A wave killed quickly
## brings the breath, and so the next wave, sooner. Pure: it is told how many
## of the wave still stand and says what just began.

enum Phase {
	IDLE,
	WARN,
	FIGHT,
	BREATH,
}

var phase: Phase = Phase.IDLE
## The phase that began on the last tick, or IDLE if none did.
var began: Phase = Phase.IDLE
## Bodies in the wave being fought, second bite and all.
var wave_size: int = 0

var _def: WaveDef
var _left: float = 0.0
var _fought: float = 0.0


func _init(def: WaveDef) -> void:
	_def = def


## `ready_for_one` is whether a wave may be called; `standing` how many of
## this wave are alive or still to come. `held` keeps the fight on: the shooters
## at its end have not finished.
func tick(delta: float, ready_for_one: bool, standing: int, held: bool = false) -> void:
	began = Phase.IDLE
	match phase:
		Phase.IDLE:
			if ready_for_one and not held:
				_begin(Phase.WARN, _def.warn_seconds)
		Phase.WARN:
			_left -= delta
			if _left <= 0.0:
				_fought = 0.0
				_begin(Phase.FIGHT, _def.fight_seconds)
		Phase.FIGHT:
			_left -= delta
			_fought += delta
			if not held and (_left <= 0.0 or _is_won(standing)):
				_begin(Phase.BREATH, _def.breath_seconds)
		Phase.BREATH:
			_left -= delta
			if _left <= 0.0:
				phase = Phase.IDLE


func _begin(next: Phase, seconds: float) -> void:
	phase = next
	began = next
	_left = seconds


func _is_won(standing: int) -> bool:
	if _fought < _def.least_fight_seconds:
		return false
	return standing <= floori(wave_size * _def.calm_share)


## No more waves: a life pod's horde has no breaths.
func stop() -> void:
	phase = Phase.IDLE
	began = Phase.IDLE


func breathing() -> bool:
	return phase == Phase.BREATH
