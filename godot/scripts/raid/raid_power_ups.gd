class_name RaidPowerUps
extends RefCounted
## Buff power-ups in the raid (Draft 50), world space. Each holds one buff
## kind: it pops up out of its kill, hangs for `delay` seconds so it is seen,
## then flies to the player and is taken within `radius` (loot never slows
## you down, pillar 6). It flies over walls: it is never lost. At most CAP
## at once; extras are refused.

const CAP := 16
## Upward drift while it pops out (px a second).
const POP_SPEED := 30.0

var delay: float = 0.35
var speed: float = 360.0
var radius: float = 18.0
var positions := PackedVector2Array()
var ages := PackedFloat32Array()
var buffs: Array[String] = []


func _init(raid_def: RaidDef = null) -> void:
	if raid_def != null:
		delay = raid_def.power_up_delay
		speed = raid_def.power_up_speed
		radius = raid_def.power_up_radius


func count() -> int:
	return buffs.size()


func add(at: Vector2, buff_id: String) -> bool:
	if buffs.size() >= CAP or buff_id.is_empty():
		return false
	positions.append(at)
	ages.append(0.0)
	buffs.append(buff_id)
	return true


## Moves them; returns the buff kinds taken this step, in order.
func step(delta: float, player: Vector2) -> Array[String]:
	var got: Array[String] = []
	var i: int = 0
	while i < buffs.size():
		ages[i] += delta
		var at: Vector2 = positions[i]
		if ages[i] < delay:
			at.y -= POP_SPEED * delta
		else:
			at = at.move_toward(player, speed * delta)
		positions[i] = at
		if ages[i] >= delay and at.distance_to(player) <= radius:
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
