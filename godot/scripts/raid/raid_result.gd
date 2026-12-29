class_name RaidResult
extends RefCounted
## What a raid hands back when the player leaves its end panel (Stage 5 plan,
## step 2): how it ended, what was carried out (an empty haul after a death),
## the pod rules in force (F3 edits included) and the dev run log row. Main
## takes it to the pod screen or home; the raid itself no longer opens them.

var outcome: String = ""
## Carried out: bits and take-home items. Empty after a death.
var haul := RaidHaul.new()
## What a death took (empty after an extraction).
var lost := RaidHaul.new()
var pod_def: PodDef
## Gear found on this hulk has no build line (Easy).
var plain_gear: bool = false
## What was left of the kit at the end: [stims, grenades].
var kit_left := PackedInt32Array([0, 0])
var log_row: Dictionary = { }


func extracted() -> bool:
	return outcome == "extracted"
