class_name CueSustain
extends RefCounted
## Tells a held trigger from single shots, for cues with a `loop` or a `tail`
## (data/cues.json). Shots closer together than the cue's `hold` seconds are
## one burst. A cue with a loop plays it from the burst's second shot; when
## the burst ends the loop stops and the tail rings out.

var _last: Dictionary[String, float] = { }
var _cues: Dictionary[String, CueDef] = { }
var _looping: Dictionary[String, bool] = { }


## A shot at `now`. True if the loop carries it, so it needs no sound of its own.
func shot(cue: CueDef, now: float) -> bool:
	if cue.hold <= 0.0:
		return false
	var held: bool = now - _last.get(cue.id, -INF) <= cue.hold
	_last[cue.id] = now
	_cues[cue.id] = cue
	if held and cue.loop != "":
		_looping[cue.id] = true
	return _looping.has(cue.id)


## Bursts over since the last call. A looping cue's lone shots (a minigun
## winding up) are not bursts and leave no tail.
func ended(now: float) -> Array[CueDef]:
	var over: Array[CueDef] = []
	for id: String in _last.keys():
		if now - _last[id] <= _cues[id].hold:
			continue
		if _cues[id].loop == "" or _looping.has(id):
			over.append(_cues[id])
		_last.erase(id)
		_looping.erase(id)
	return over
