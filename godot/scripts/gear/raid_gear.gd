class_name RaidGear
extends RefCounted
## The gear worn in one raid, scene-free: its totals, and the implants that
## wait for something to happen (a dash, kills, a hit, a killing blow).

var stats: GearStats
var rules: GearRules
## The static nerve went off this tick with this much damage (caller clears).
var shock_due: float = 0.0
## The spare heart was just used (caller clears).
var just_revived: bool = false

var _adrenal_left: float = 0.0
var _nerve_rest: float = 0.0
var _kills: int = 0
var _heart_used: bool = false


func _init(worn: GearStats, gear_rules: GearRules) -> void:
	stats = worn
	rules = gear_rules


## Runs the timers. True when the damage bonus came or went.
func tick(delta: float, dashing: bool) -> bool:
	var before: float = damage_bonus()
	_nerve_rest = maxf(_nerve_rest - delta, 0.0)
	_adrenal_left = rules.adrenal_seconds if dashing else maxf(_adrenal_left - delta, 0.0)
	return before != damage_bonus()


## The adrenal gland's extra damage right now.
func damage_bonus() -> float:
	return stats.total("adrenal") if _adrenal_left > 0.0 else 0.0


## What is left of a hit after armour. Running out of air ignores armour.
func soften(amount: float, cause: String) -> float:
	if cause == "oxygen":
		return amount
	return amount * (1.0 - minf(stats.total("armour"), rules.max_armour))


## A hit landed: the static nerve answers unless it is resting.
func on_hurt(cause: String) -> void:
	if cause != "oxygen" and stats.total("nerve") > 0.0 and _nerve_rest <= 0.0:
		_nerve_rest = rules.nerve_cooldown
		shock_due = stats.total("nerve")


## One kill. Returns the health it gives back (the clot weave).
func on_kill() -> float:
	var every: int = roundi(stats.total("clot"))
	if every <= 0:
		return 0.0
	_kills += 1
	if _kills < every:
		return 0.0
	_kills = 0
	return 1.0


## A killing blow: the health to get up with, once a raid; 0 for none.
func spend_heart(cause: String) -> float:
	if _heart_used or cause == "oxygen" or stats.total("heart") <= 0.0:
		return 0.0
	_heart_used = true
	just_revived = true
	return stats.total("heart")
