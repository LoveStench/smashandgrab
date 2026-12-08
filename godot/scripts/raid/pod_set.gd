class_name PodSet
extends RefCounted
## Escape pods. Standing in a pod's zone runs its launch timer and sounds the
## alarm; leaving pauses the timer (progress is kept) and the alarm lingers a
## few seconds. The alarm widens agro range while it sounds. Events (cue id +
## position) are queued for cues and cleared by the caller.

var positions: Array[Vector2] = []
var progress := PackedFloat32Array()
## Index of the pod that launched, or -1.
var launched: int = -1
var event_ids: Array[StringName] = []
var event_positions := PackedVector2Array()

var _def: RaidDef
var _alarm_left: float = 0.0
var _alarm_on: bool = false
var _active: int = -1


func _init(pod_positions: Array[Vector2], raid_def: RaidDef) -> void:
	positions = pod_positions
	_def = raid_def
	progress.resize(positions.size())


func launch_seconds() -> float:
	return _def.pod_seconds


func alarm_active() -> bool:
	return _alarm_on


## Pod the player is standing in, or -1.
func pod_at(at: Vector2) -> int:
	for i: int in positions.size():
		if positions[i].distance_to(at) <= _def.pod_radius:
			return i
	return -1


## Seconds left on the pod the player is in (or -1 if not in one).
func seconds_left() -> float:
	return _def.pod_seconds - progress[_active] if _active >= 0 else -1.0


func tick(delta: float, player_pos: Vector2) -> void:
	if launched >= 0:
		return
	_active = pod_at(player_pos)
	if _active >= 0:
		_alarm_left = _def.alarm_linger
		_set_alarm(true, positions[_active])
		_count_down(_active, delta)
	elif _alarm_on:
		_alarm_left -= delta
		if _alarm_left <= 0.0:
			_set_alarm(false, player_pos)


func clear_events() -> void:
	event_ids.clear()
	event_positions.clear()


func _count_down(i: int, delta: float) -> void:
	var before: float = progress[i]
	progress[i] = minf(before + delta, _def.pod_seconds)
	if floorf(progress[i]) > floorf(before) and progress[i] < _def.pod_seconds:
		_event(&"pod_alarm_tick", positions[i])
	if progress[i] >= _def.pod_seconds:
		launched = i
		_set_alarm(false, positions[i])
		_event(&"extraction", positions[i])


func _set_alarm(on: bool, at: Vector2) -> void:
	if on == _alarm_on:
		return
	_alarm_on = on
	_event(&"pod_alarm_start" if on else &"pod_alarm_end", at)


func _event(id: StringName, at: Vector2) -> void:
	event_ids.append(id)
	event_positions.append(at)
