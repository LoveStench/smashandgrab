class_name FieldPair
extends RefCounted
## The ground and air flow fields on one grid, both bounded to the same box
## round the player. Rebuilds are staggered so no tick pays for both: the
## ground field rebuilds when the target cell changes (or the grid changes),
## and the air field follows on the next update.

var ground: FlowField
var air: FlowField
## What the last update() rebuilt (for probes and tests).
var rebuilt_ground: bool = false
var rebuilt_air: bool = false

var _air_pending: bool = false
var _dirty: bool = false


func _init(grid: RoomGrid, box: Vector2i) -> void:
	ground = FlowField.new(grid, false, box)
	air = FlowField.new(grid, true, box)


## Builds both fields at once (level load and resets only).
func build_now(target: Vector2i) -> void:
	ground.build(target)
	air.build(target)
	_air_pending = false
	_dirty = false


## Call when the grid changed (a bulkhead opened, closed or broke).
func invalidate() -> void:
	_dirty = true


## Once per tick with the player's cell.
func update(target: Vector2i) -> void:
	rebuilt_ground = false
	rebuilt_air = false
	if _dirty or target != ground.target_cell:
		ground.build(target)
		rebuilt_ground = true
		_air_pending = true
		_dirty = false
	elif _air_pending:
		air.build(ground.target_cell)
		rebuilt_air = true
		_air_pending = false
