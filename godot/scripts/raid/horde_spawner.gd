class_name HordeSpawner
extends RefCounted
## When and where enemies arrive from off screen (DESIGN §5, Draft 40): the
## stream, whose rate follows threat, and the horde a life pod angers, whose
## rate doubles every ramp period up to a cap and never stops. Spawn cells are
## off screen but inside the flow field's box, on walkable floor with a route
## to the player, so they arrive on the field rather than wandering.

const TRIES_PER_SPAWN := 12
const SCREEN_MARGIN := 2 ## Cells beyond the visible screen.

## Seconds since the horde was angered.
var elapsed: float = 0.0
var _def: RaidDef
var _owed: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(raid_def: RaidDef, rng_seed: int) -> void:
	_def = raid_def
	_rng.seed = rng_seed


## Horde spawns per second `seconds` after it was angered.
func rate_at(seconds: float) -> float:
	var rate: float = _def.horde_spawn_rate * pow(2.0, seconds / _def.horde_ramp_seconds)
	return minf(rate, _def.horde_max_rate)


## Stream spawns per second at `threat` (0-100).
func stream_rate(threat: float) -> float:
	return lerpf(_def.stream_at_zero, _def.stream_at_hundred, threat / ThreatMeter.FULL)


## The stream holds off while this many enemies are awake.
func stream_cap(threat: float) -> int:
	return roundi(
		lerpf(_def.stream_awake_at_zero, _def.stream_awake_at_hundred, threat / ThreatMeter.FULL)
	)


func stream(delta: float, threat: float, rate_scale: float) -> int:
	return _due(stream_rate(threat) * rate_scale * delta)


## Advances the horde's ramp; returns how many enemies to spawn this tick.
func horde(delta: float, rate_scale: float) -> int:
	elapsed += delta
	return _due(rate_at(elapsed) * rate_scale * delta)


func _due(amount: float) -> int:
	_owed += amount
	var due: int = floori(_owed)
	_owed -= due
	return due


## A spawn position off `screen` (cells) inside `field`'s box, and not within
## `pod_no_spawn_radius` of any of `pods` (Draft 42), or INF if none found.
func pick_cell(
	grid: RoomGrid,
	field: FlowField,
	screen: Rect2i,
	pods: Array[Vector2] = [],
) -> Vector2:
	var visible: Rect2i = screen.grow(SCREEN_MARGIN)
	for k: int in TRIES_PER_SPAWN:
		var cell := Vector2i(
			_rng.randi_range(field.box.position.x, field.box.end.x - 1),
			_rng.randi_range(field.box.position.y, field.box.end.y - 1),
		)
		if visible.has_point(cell) or grid.blocks(cell, true):
			continue
		if field.distance(cell) == FlowField.UNREACHABLE:
			continue
		var at: Vector2 = RoomGrid.cell_center(cell)
		if _near_pod(at, pods):
			continue
		return at
	return Vector2.INF


func _near_pod(at: Vector2, pods: Array[Vector2]) -> bool:
	var reach_sq: float = _def.pod_no_spawn_radius * _def.pod_no_spawn_radius
	for pod: Vector2 in pods:
		if at.distance_squared_to(pod) < reach_sq:
			return true
	return false
