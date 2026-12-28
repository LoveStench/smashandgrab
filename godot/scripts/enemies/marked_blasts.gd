class_name MarkedBlasts
extends RefCounted
## Circles marked on the floor that blow up after a fuse (Draft 68). They hurt
## the player only, cannot be cut, and are drawn at the size they hurt. Pure:
## the raid scene steps them and clears the events.

var positions := PackedVector2Array()
var radii := PackedFloat32Array()
var fuses := PackedFloat32Array()
## Seconds until each lands.
var left := PackedFloat32Array()
## Where one was marked, and where one blew up, until the caller clears them.
var marked := PackedVector2Array()
var landed := PackedVector2Array()

var _damage := PackedFloat32Array()


func count() -> int:
	return positions.size()


func mark(at: Vector2, radius: float, damage: float, fuse: float) -> void:
	positions.append(at)
	radii.append(radius)
	fuses.append(maxf(fuse, 0.001))
	left.append(fuse)
	_damage.append(damage)
	marked.append(at)


## Burns the fuses down. Returns the damage to a player standing in one.
func step(delta: float, player_pos: Vector2) -> float:
	var dealt: float = 0.0
	for k: int in range(count() - 1, -1, -1):
		left[k] -= delta
		if left[k] > 0.0:
			continue
		if positions[k].distance_to(player_pos) <= radii[k]:
			dealt += _damage[k]
		landed.append(positions[k])
		_remove(k)
	return dealt


## 0 as it is marked, 1 as it blows up.
func burnt(k: int) -> float:
	return clampf(1.0 - left[k] / fuses[k], 0.0, 1.0)


func clear() -> void:
	while count() > 0:
		_remove(count() - 1)


func _remove(k: int) -> void:
	positions.remove_at(k)
	radii.remove_at(k)
	fuses.remove_at(k)
	left.remove_at(k)
	_damage.remove_at(k)
