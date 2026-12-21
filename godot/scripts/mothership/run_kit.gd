class_name RunKit
extends RefCounted
## What one raid takes in (Stage 5 step 3; Draft 40: two weapons, no ammo):
## the guns, the supplies it starts with, what of them was bought (the
## refundable part, Draft 30) and what was paid. Made by LaunchRules at the S2
## write; read back by ResultRules at S3.

var freebie: bool = false
## The weapon in each slot ("" for an empty second slot).
var weapon_ids := PackedStringArray(["", ""])
## Your own guns' stacks by slot (null with the freebie): they return to
## their loadout slots on extraction.
var guns: Array[PodSlot] = [null, null]
var stims: int = 0
var grenades: int = 0
var stims_bought: int = 0
var grenades_bought: int = 0
var paid: int = 0
## The run's buffs (Draft 50): the raid makes them (empty) unless the kit
## brings some, and fills them from elite and nest drops. Run power: never
## saved.
var buffs: RunBuffs


## The weapons taken, without empty slots.
func taken() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in weapon_ids:
		if not id.is_empty():
			ids.append(id)
	return ids
