class_name HitThrob
extends RefCounted
## Hit feedback for anchored creatures (nests; Draft 29, "hive needs hit
## feedback"): each hit swells the creature in proportion to the damage, a
## throb that builds under sustained fire and settles once it stops.
## Tracked by stable enemy id; scene-free.

## Swell per whole max_health of damage, the swell every hit adds at least,
## the largest swell, and how fast it settles (per second, exponential).
const GAIN := 1.5
const KICK := 0.04
const MAX_SWELL := 0.22
const SETTLE := 6.0
const THROB_HZ := 7.0

var _swell: Dictionary[int, float] = { }
var _health: Dictionary[int, float] = { }
var _seen: Dictionary[int, bool] = { }
var _time: float = 0.0


## Records enemy `id`'s health; a drop since last time swells it.
func note(id: int, health: float, max_health: float) -> void:
	_seen[id] = true
	var last: float = _health.get(id, health)
	_health[id] = health
	if health < last:
		var add: float = KICK + (last - health) / maxf(max_health, 1.0) * GAIN
		_swell[id] = minf(_swell.get(id, 0.0) + add, MAX_SWELL)


## Scale for enemy `id` this frame (1 at rest).
func scale_of(id: int) -> float:
	var swell: float = _swell.get(id, 0.0)
	if swell <= 0.0:
		return 1.0
	return 1.0 + swell * (0.75 + 0.25 * sin(_time * TAU * THROB_HZ))


func swell_of(id: int) -> float:
	return _swell.get(id, 0.0)


## Settles every swell and forgets ids not noted since the last tick (dead).
func tick(delta: float) -> void:
	_time += delta
	var fade: float = exp(-SETTLE * delta)
	for id: int in _swell.keys():
		_swell[id] *= fade
		if _swell[id] < 0.002:
			_swell.erase(id)
	for id: int in _health.keys():
		if not _seen.has(id):
			_health.erase(id)
			_swell.erase(id)
	_seen.clear()
