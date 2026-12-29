class_name UpgradeBase
extends RefCounted
## Where the numbers an upgrade moves stand now (Draft 70): the game's own value
## plus what is owned. UpgradeLook puts them in words. Pure.

var pod_slots: int = 0
var implants: int = 0
var minor_parts: int = 0
var dash_seconds: float = 0.0
## Each buff slot's buffs, by name.
var buffs: Array[String] = []
var upgrades := Upgrades.new()


func now(effect: String) -> float:
	match effect:
		"pod_slots":
			return pod_slots + upgrades.total(effect)
		"implant_slots":
			return implants + upgrades.total(effect)
		"minor_discount":
			return maxf(minor_parts - upgrades.total(effect), 1.0)
		"dash_cooldown":
			return dash_seconds - upgrades.total(effect)
	return upgrades.total(effect)


## What owning `node` adds: some numbers get better by going down.
func step(node: UpgradeNode) -> float:
	return -node.amount if node.effect in ["minor_discount", "dash_cooldown"] else node.amount


## The buffs the next slot brings, or every one you have.
func next_buffs(owned: bool) -> String:
	var have: int = upgrades.count("buff_slots")
	if owned:
		return ", ".join(buffs.slice(0, have))
	return buffs[have] if have < buffs.size() else ""
