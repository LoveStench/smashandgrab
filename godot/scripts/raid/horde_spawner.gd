class_name HordeSpawner
extends RefCounted
## Horde angered: a wave of horde_size enemies, spawned on a rate that ramps up (the rate doubles every ramp
## period, up to a cap). Spawn cells are off screen but inside the flow
## field's box, on walkable floor with a route to the player, so the horde
## arrives on the field rather than wandering.

const TRIES_PER_SPAWN := 12
const SCREEN_MARGIN := 2 ## Cells beyond the visible screen.

var elapsed: float = 0.0
## Enemies of the angered wave spawned so far.
var sent: int = 0
var _def: RaidDef
var _owed: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(raid_def: RaidDef, rng_seed: int) -> void:
	_def = raid_def
	_rng.seed = rng_seed


## Back to the start of the ramp (the horde calmed).
func reset() -> void:
	elapsed = 0.0
	sent = 0
	_owed = 0.0


## Spawns per second `seconds` after the horde was angered.
func rate_at(seconds: float) -> float:
	var rate: float = _def.horde_spawn_rate * pow(2.0, seconds / _def.horde_ramp_seconds)
	return minf(rate, _def.horde_max_rate)


## Advances the ramp at `rate_scale` of the rate; returns how many enemies to spawn this tick.
func tick(delta: float, rate_scale: float = 1.0) -> int:
	elapsed += delta
	_owed += rate_at(elapsed) * rate_scale * delta
	var due: int = floori(_owed)
	_owed -= due
	return due


## A spawn position off `screen` (cells) inside `field`'s box, or INF if none found.
func pick_cell(grid: RoomGrid, field: FlowField, screen: Rect2i) -> Vector2:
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
		return RoomGrid.cell_center(cell)
	return Vector2.INF
