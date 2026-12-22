class_name LobSim
extends RefCounted
## Things a gun throws at the cursor (Draft 53), scene-free: shells, tar, bile,
## mines and turrets in the air. Each lands once, where GrenadeSim.landing_point
## says, and is reported in landed_* for GunRig.

const MAX := 48

var positions := PackedVector2Array()
var guns: Array[WeaponDef] = []
## True for a shell's own bomblets, which do not split again.
var small := PackedByteArray()
var landed_at := PackedVector2Array()
var landed_guns: Array[WeaponDef] = []
var landed_small := PackedByteArray()

var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _ages := PackedFloat32Array()
var _flights := PackedFloat32Array()


func count() -> int:
	return positions.size()


func throw(from: Vector2, to: Vector2, gun: WeaponDef, flight: float, is_small: bool) -> void:
	if count() >= MAX:
		return
	positions.append(from)
	guns.append(gun)
	small.append(1 if is_small else 0)
	_from.append(from)
	_to.append(to)
	_ages.append(0.0)
	_flights.append(maxf(flight, 0.01))


func step(delta: float) -> void:
	for k: int in range(count() - 1, -1, -1):
		_ages[k] += delta
		positions[k] = _from[k].lerp(_to[k], flown(k))
		if _ages[k] >= _flights[k]:
			landed_at.append(_to[k])
			landed_guns.append(guns[k])
			landed_small.append(small[k])
			_remove(k)


## 0 at the throw, 1 as it lands.
func flown(k: int) -> float:
	return minf(_ages[k] / _flights[k], 1.0)


func clear_landed() -> void:
	landed_at.clear()
	landed_guns.clear()
	landed_small.clear()


func clear() -> void:
	clear_landed()
	while count() > 0:
		_remove(count() - 1)


func _remove(k: int) -> void:
	positions.remove_at(k)
	guns.remove_at(k)
	small.remove_at(k)
	_from.remove_at(k)
	_to.remove_at(k)
	_ages.remove_at(k)
	_flights.remove_at(k)
