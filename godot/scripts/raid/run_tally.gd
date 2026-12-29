class_name RunTally
extends RefCounted
## What a raid did to the player and what they used (the dev run log, Draft
## 71), scene-free: damage taken by cause, stims and grenades used, seconds
## each gun was in hand, and when threat first reached S. The raid scene tells
## it; it changes nothing.

const NEVER := -1.0
const RANK_S := 3

## Damage that got through, by cause.
var hurt: Dictionary[String, float] = { }
## Seconds each gun was in hand, by weapon id.
var guns: Dictionary[String, float] = { }
var seconds: float = 0.0
var s_at: float = NEVER


func took(amount: float, cause: String) -> void:
	if amount > 0.0:
		hurt[cause] = hurt.get(cause, 0.0) + amount


## Damage from any of `causes`.
func took_from(causes: Array[String]) -> float:
	var total: float = 0.0
	for cause: String in causes:
		total += hurt.get(cause, 0.0)
	return total


func tick(delta: float, gun: String, rank: int) -> void:
	seconds += delta
	if not gun.is_empty():
		guns[gun] = guns.get(gun, 0.0) + delta
	if s_at == NEVER and rank >= RANK_S:
		s_at = seconds


## The run log's columns.
func row(supplies: Consumables) -> Dictionary:
	return {
		"damage_taken": words(hurt),
		"gun_seconds": words(guns),
		"s_at": "" if s_at == NEVER else str(roundi(s_at)),
		"stims_used": supplies.stims_used,
		"grenades_used": supplies.grenades_used,
	}


## "swarm:41 spitter:14", the most first.
static func words(amounts: Dictionary[String, float]) -> String:
	var ids: Array = amounts.keys()
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			return amounts[a] > amounts[b],
	)
	var out := PackedStringArray()
	for id: String in ids:
		out.append("%s:%d" % [id, roundi(amounts[id])])
	return " ".join(out)
