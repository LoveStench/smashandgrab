class_name Consumables
extends RefCounted
## Stims and grenades carried in a raid (run power). Pickups add up to the
## cap; using one spends it. Caps are data (player.json) until the open
## design question on consumable caps is settled.

var stims: int = 0
var grenades: int = 0
var max_stims: int = 5
var max_grenades: int = 5
## Used so far this raid (the run log).
var stims_used: int = 0
var grenades_used: int = 0


func _init(stim_cap: int = 5, grenade_cap: int = 5) -> void:
	max_stims = maxi(stim_cap, 0)
	max_grenades = maxi(grenade_cap, 0)


## Adds stims; returns how many fit.
func add_stims(amount: int) -> int:
	var taken: int = clampi(amount, 0, max_stims - stims)
	stims += taken
	return taken


func add_grenades(amount: int) -> int:
	var taken: int = clampi(amount, 0, max_grenades - grenades)
	grenades += taken
	return taken


func use_stim() -> bool:
	if stims <= 0:
		return false
	stims -= 1
	stims_used += 1
	return true


func use_grenade() -> bool:
	if grenades <= 0:
		return false
	grenades -= 1
	grenades_used += 1
	return true
