class_name PodSet
extends RefCounted
## Emergency life pods (DESIGN §5, Draft 40), each set into a wall. Setting one
## off cannot be undone: the others go dead and it counts down wherever you
## are. Then it is ready and waits; standing in its boarding zone (a half
## circle out from the wall) for a moment takes you home. Events (cue id +
## position) are queued for cues and cleared by the caller.

const NONE := -1
## From a pod's cell centre back to the wall it is set into.
const TO_WALL := 16.0
## How far the hatch goes back from there: seen from the front, and any other way.
const HATCH_TALL := 64.0
const HATCH_DEEP := 32.0

var positions: Array[Vector2] = []
## The way out from the wall, per pod (ZERO: no wall beside it, so its zone is
## a full circle).
var facings: Array[Vector2] = []
## The pod set off, or NONE.
var active: int = NONE
## Index of the pod that launched, or NONE.
var launched: int = NONE
var ready: bool = false
## Seconds since the ready pod could have been boarded (run log).
var waited: float = 0.0
var event_ids: Array[StringName] = []
var event_positions := PackedVector2Array()

var _def: RaidDef
var _elapsed: float = 0.0
var _boarding: float = 0.0


func _init(
	pod_positions: Array[Vector2],
	raid_def: RaidDef,
	pod_facings: Array[Vector2] = [],
) -> void:
	positions = pod_positions
	_def = raid_def
	facings = pod_facings.duplicate()
	while facings.size() < positions.size():
		facings.append(Vector2.ZERO)


func alarm_active() -> bool:
	return active != NONE


## The pod F would set off from `at`, or NONE (always, once one is going).
func in_reach(at: Vector2) -> int:
	if active != NONE:
		return NONE
	for i: int in positions.size():
		if positions[i].distance_to(at) <= _def.pod_reach:
			return i
	return NONE


## Sets pod `i` off. False if one is already going.
func start(i: int) -> bool:
	if active != NONE or i < 0 or i >= positions.size():
		return false
	active = i
	_event(&"pod_alarm_start")
	return true


## The middle of pod `i`'s boarding zone: where it meets the wall.
func zone_origin(i: int) -> Vector2:
	return positions[i] - facings[i] * TO_WALL


## All of pod `i` that is drawn: the hatch in its wall and the zone in front.
func area(i: int) -> Rect2:
	var at: Vector2 = zone_origin(i)
	var out: Vector2 = facings[i]
	var reach: float = _def.pod_radius
	var box := Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0)
	if out == Vector2.ZERO:
		return box
	var half: Vector2 = Vector2(absf(out.y), absf(out.x)) * reach
	var wall: Vector2 = at - out * (HATCH_TALL if out.y > 0.5 else HATCH_DEEP)
	var far: Vector2 = at + out * reach
	return Rect2(wall - half, Vector2.ZERO).expand(wall + half).expand(far - half).expand(
		far + half
	)


func in_zone(i: int, at: Vector2) -> bool:
	var offset: Vector2 = at - zone_origin(i)
	return offset.length() <= _def.pod_radius and offset.dot(facings[i]) >= 0.0


func seconds_left() -> float:
	return maxf(_def.pod_seconds - _elapsed, 0.0)


## Share of the countdown done (0-1).
func progress() -> float:
	return clampf(_elapsed / _def.pod_seconds, 0.0, 1.0) if active != NONE else 0.0


func is_boarding() -> bool:
	return _boarding > 0.0


## The pod the HUD's arrow points to from `at`: the one going, else the nearest.
func pointed(at: Vector2) -> int:
	if active != NONE:
		return active
	var best: int = NONE
	for i: int in positions.size():
		if best == NONE or positions[i].distance_to(at) < positions[best].distance_to(at):
			best = i
	return best


func tick(delta: float, player_pos: Vector2) -> void:
	if active == NONE or launched != NONE:
		return
	if not ready:
		_count_down(delta)
		return
	waited += delta
	_boarding = _boarding + delta if in_zone(active, player_pos) else 0.0
	if _boarding >= maxf(_def.pod_board_seconds, 0.001):
		launched = active
		_event(&"extraction")


func clear_events() -> void:
	event_ids.clear()
	event_positions.clear()


func _count_down(delta: float) -> void:
	var before: float = _elapsed
	_elapsed += delta
	if _elapsed >= _def.pod_seconds:
		ready = true
		_event(&"pod_ready")
	elif floorf(_elapsed) > floorf(before):
		_event(&"pod_alarm_tick")


func _event(id: StringName) -> void:
	event_ids.append(id)
	event_positions.append(positions[active])
