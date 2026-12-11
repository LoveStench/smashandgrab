class_name PowerUps
extends RefCounted
## Power-ups in the entry: each holds one buff kind. It pops out of a dead
## foe, drifts for power_up_delay seconds, then flies to the ship and is
## collected inside pickup_radius. No more than CAP at once (the oldest
## wait in the list; extras are refused).

const CAP := 32
const POP_SPEED := 40.0 ## Upward drift while it pops out.

var positions := PackedVector2Array()
var ages := PackedFloat32Array()
var buffs: Array[String] = []


func count() -> int:
	return buffs.size()


func add(at: Vector2, buff_id: String) -> bool:
	if buffs.size() >= CAP:
		return false
	positions.append(at)
	ages.append(0.0)
	buffs.append(buff_id)
	return true


## Moves them; returns the buff kinds collected this step, in order.
func step(delta: float, ship: Vector2, def: EntryDef) -> Array[String]:
	var got: Array[String] = []
	var i: int = 0
	while i < buffs.size():
		ages[i] += delta
		var at: Vector2 = positions[i]
		if ages[i] < def.power_up_delay:
			at.y -= POP_SPEED * delta
		else:
			at = at.move_toward(ship, def.power_up_speed * delta)
		positions[i] = at
		if at.distance_to(ship) <= def.pickup_radius:
			got.append(buffs[i])
			_remove(i)
		else:
			i += 1
	return got


func clear() -> void:
	positions.clear()
	ages.clear()
	buffs.clear()


func _remove(i: int) -> void:
	positions.remove_at(i)
	ages.remove_at(i)
	buffs.remove_at(i)
