class_name ModKills
extends RefCounted
## What a gun's mods pay for each kill (Draft 58), scene-free: a share of a bit
## at a time, every tenth kill a burst, every sixth a sip of health, and loot
## pulled over. The raid reads what is due after each kill, and pulls once a
## tick however many died.

## Bits to throw out and health to give back for the kill just counted.
var bits: int = 0
var health: float = 0.0
## The kill just counted was a jackpot (Motherlode).
var jackpot: bool = false
## Where to pull loot from this tick, and how far round it (0 for nowhere).
var pull_at := Vector2.ZERO
var pull_reach: float = 0.0

var _owed: float = 0.0
## Gun (WeaponDef.source) -> its kills.
var _kills: Dictionary[String, int] = { }


func on_kill(gun: WeaponDef, at: Vector2) -> void:
	var kills: int = _kills.get(gun.source(), 0) + 1
	_kills[gun.source()] = kills
	_owed += gun.bits_share
	bits = floori(_owed)
	_owed -= bits
	jackpot = gun.jackpot_every > 0 and kills % gun.jackpot_every == 0
	if jackpot:
		bits += gun.jackpot_bits
	health = 1.0 if gun.heal_every > 0 and kills % gun.heal_every == 0 else 0.0
	if gun.pull_reach > 0.0:
		pull_at = at
		pull_reach = gun.pull_reach
