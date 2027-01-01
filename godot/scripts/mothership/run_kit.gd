class_name RunKit
extends RefCounted
## What one raid takes in (Stage 5 step 3; Draft 40: two weapons, no ammo):
## the guns, the supplies it starts with, what of them was bought (the
## refundable part, Draft 30) and what was paid. Made by LaunchRules at the S2
## write; read back by ResultRules at S3.

var freebie: bool = false
## The weapon in each slot ("" for an empty second slot).
var weapon_ids := PackedStringArray(["", ""])
## Which slots hold a matching pair (Draft 58).
var pairs: Array[bool] = [false, false]
## Your own guns' stacks by slot, mods and all (null with the freebie): they return to
## their loadout slots on extraction.
var guns: Array[PodSlot] = [null, null]
## The gear worn, by GearRules place; it comes home like the guns. None with
## the freebie.
var gear: Array[PodSlot] = Profile.bare()
var stims: int = 0
var grenades: int = 0
var stims_bought: int = 0
var grenades_bought: int = 0
var paid: int = 0
## The run's buffs (Draft 50): the raid makes them (empty) unless the kit
## brings some, and fills them from elite and nest drops. Run power: never
## saved.
var buffs: RunBuffs
## The run-start buffs bought at the cannon (Draft 51), in slots of their own,
## and the bits paid for them (never refunded).
var start_buffs: RunBuffs
var buff_bits: int = 0
## The owned upgrades this run has, and what watches its quests (Main sets
## both; null in tests that build a kit by hand).
var upgrades: Upgrades
var tracker: QuestTracker
## The save's ritual level and its luck with parts at the launch (Draft 59).
var ritual_level: int = 0
## How often you have got out alive before this run.
var extracted: int = 0
var part_misses: int = 0
## Every nest leaves a monster part: somebody waits for your first (Arrivals).
var sure_parts: bool = false


## The weapons taken, without empty slots.
func taken() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in weapon_ids:
		if not id.is_empty():
			ids.append(id)
	return ids
