class_name GrenadeSim
extends RefCounted
## Frag grenades in the air (DESIGN §5, Draft 20), scene-free. A throw picks
## its landing point at once: the cursor, capped at the range, cut short by
## the first cell a flyer cannot enter (walls, closed bulkheads, intact
## containers); gaps and enemies do not stop it. The grenade travels there
## over the flight time and bursts once, fuse seconds after the throw.
## Bursts are reported in `blasts`; the caller applies them and clears it.

## Landing is traced in steps of this many pixels.
const TRACE_STEP := 4.0

var positions := PackedVector2Array()
## Fuse progress per grenade, 0 at the throw and 1 when it bursts.
var fuse := PackedFloat32Array()
var blasts := PackedVector2Array()

var _def: KitDef
var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _ages := PackedFloat32Array()


func _init(def: KitDef) -> void:
	_def = def


func count() -> int:
	return positions.size()


## Throws one from `from` towards `target`. False if too many are in the air.
func throw(from: Vector2, target: Vector2, grid: RoomGrid) -> bool:
	if count() >= _def.grenade_max_in_air:
		return false
	var landing: Vector2 = landing_point(grid, from, target, _def.grenade_range)
	_from.append(from)
	_to.append(landing)
	_ages.append(0.0)
	positions.append(from)
	fuse.append(0.0)
	return true


## Where a grenade thrown from `from` at `target` comes down.
static func landing_point(grid: RoomGrid, from: Vector2, target: Vector2, reach: float) -> Vector2:
	var to_target: Vector2 = target - from
	var length: float = minf(to_target.length(), reach)
	if length <= 0.0:
		return from
	var direction: Vector2 = to_target / to_target.length()
	var travelled: float = 0.0
	while travelled < length:
		var next: float = minf(travelled + TRACE_STEP, length)
		if grid.blocks(RoomGrid.world_to_cell(from + direction * next), false):
			break
		travelled = next
	return from + direction * travelled


func step(delta: float) -> void:
	var k: int = 0
	while k < _ages.size():
		_ages[k] += delta
		var flown: float = minf(_ages[k] / _def.grenade_flight_seconds, 1.0)
		positions[k] = _from[k].lerp(_to[k], flown)
		fuse[k] = minf(_ages[k] / _def.grenade_fuse_seconds, 1.0)
		if _ages[k] >= _def.grenade_fuse_seconds:
			blasts.append(_to[k])
			_remove(k)
		else:
			k += 1


## Height above the floor for drawing (0 on the ground), peaking mid-flight.
func height(k: int, peak: float) -> float:
	var flown: float = minf(_ages[k] / _def.grenade_flight_seconds, 1.0)
	return sin(flown * PI) * peak


func _remove(k: int) -> void:
	_from.remove_at(k)
	_to.remove_at(k)
	_ages.remove_at(k)
	positions.remove_at(k)
	fuse.remove_at(k)
