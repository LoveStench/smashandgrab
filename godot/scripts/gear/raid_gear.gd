class_name RaidGear
extends RefCounted
## The gear worn in one raid, scene-free: its totals, and the implants that
## wait for something to happen (a dash, kills, a hit, a killing blow).

## A slash that hits this many drinks.
const CROWD := 3

var stats: GearStats
var rules: GearRules
## The static nerve went off this tick with this much damage (caller clears).
var shock_due: float = 0.0
## The spare heart was just used (caller clears).
var just_revived: bool = false

## A dash, or a slash that hit, was this recent (rules.adrenal_seconds each).
var _dash_left: float = 0.0
var _slash_left: float = 0.0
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
	_dash_left = rules.adrenal_seconds if dashing else maxf(_dash_left - delta, 0.0)
	_slash_left = maxf(_slash_left - delta, 0.0)
	return before != damage_bonus()


func is_after_dash() -> bool:
	return _dash_left > 0.0


## The adrenal gland's and the Slipstream line's extra damage right now.
func damage_bonus() -> float:
	return stats.total("adrenal") + stats.total("slip") if is_after_dash() else 0.0


## What a slash is multiplied by right now.
func slash_scale() -> float:
	return (1.0 + stats.total("cut")) * (1.0 + damage_bonus())


## A slash hit something. True if that put the Red mist line's guard up.
func on_slash() -> bool:
	var was_up: bool = _slash_left > 0.0
	_slash_left = rules.adrenal_seconds
	return not was_up and stats.total("guard") > 0.0


## The health a slash that hit this many gives back.
func slash_heal(hits: int) -> float:
	return stats.total("drink") if hits >= CROWD else 0.0


## The damage cut for a moment after a dash and after a slash.
func _brief_guard() -> float:
	var guard: float = stats.total("slick") if is_after_dash() else 0.0
	return guard + (stats.total("guard") if _slash_left > 0.0 else 0.0)


## What is left of a hit after armour. Running out of air ignores armour.
func soften(amount: float, cause: String) -> float:
	if cause == "oxygen":
		return amount
	var through: float = (1.0 - stats.total("armour")) * (1.0 - _brief_guard())
	return amount * maxf(through, 1.0 - rules.max_armour)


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
