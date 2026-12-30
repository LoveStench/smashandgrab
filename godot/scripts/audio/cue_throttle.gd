class_name CueThrottle
extends RefCounted
## Decides whether a cue may play now, so a 300-enemy swarm shares a few
## voices instead of stacking hundreds of sounds.

var _last_played: Dictionary[String, float] = { }


func allow(cue: CueDef, now: float, active_voices: int) -> bool:
	if active_voices >= cue.max_voices and not cue.steal:
		return false
	if now - _last_played.get(cue.id, -INF) < cue.min_interval:
		return false
	_last_played[cue.id] = now
	return true
