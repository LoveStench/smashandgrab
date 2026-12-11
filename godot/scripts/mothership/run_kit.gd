class_name RunKit
extends RefCounted
## What one raid takes in (Stage 5 step 3): the gun, the supplies it starts
## with, what of them was bought (the refundable part, Draft 30) and what was
## paid. Made by LaunchRules at the S2 write; read back by ResultRules at S3.

var freebie: bool = false
var weapon_id: String = ""
## Your own gun's stack (null with the freebie): it returns to the loadout
## slot on extraction.
var gun: PodSlot
var ammo: int = 0
var stims: int = 0
var grenades: int = 0
var ammo_bought: int = 0
var stims_bought: int = 0
var grenades_bought: int = 0
var paid: int = 0
## Buffs from the entry (Stage 6); null when the entry was not played or
## skipped. Run power: never saved.
var buffs: RunBuffs
