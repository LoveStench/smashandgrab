class_name UpgradeLook
extends RefCounted
## How an upgrade shows on its cartridge (Draft 70): a picture and a name for what
## it does, and the number it moves, worked out from what is owned, because
## upgrades are bought in any order. Pure.

## Effect -> [icon (UiIcons or LootIcons), name].
const LOOKS := {
	"pod_slots": ["pod", "Pod"],
	"readout_enemies": ["read", "Readout: enemies"],
	"readout_elites": ["read", "Readout: elites"],
	"readout_nests": ["read", "Readout: nests"],
	"readout_loot": ["read", "Readout: loot"],
	"buff_slots": ["buff", "Buff slot"],
	"minor_discount": ["altar", "Minor rituals"],
	"max_health": ["heart_common", "Max health"],
	"dash_cooldown": ["boots_rare", "Dash cooldown"],
	"dash_charges": ["boots_epic", "Second dash"],
	"magnet": ["tractor_coil", "Magnet"],
	"oxygen": ["air", "Oxygen"],
	"stim_heal": ["stim", "Stim healing"],
	"stim_cap": ["stim", "Stims carried"],
	"bench": ["bench", "Bench"],
	"freebie_grenades": ["grenade", "Freebie grenade"],
	"freebie_stims": ["stim", "Freebie stim"],
	"freebie_shotgun": ["shotgun", "Freebie shotgun"],
	"flesh_blueprints": ["maw", "Flesh guns"],
	"implant_slots": ["sock", "Implant socket"],
	"mod_feed": ["quick_feed", "Feed mod slot"],
	"mod_utility": ["heavy_grip", "Utility mod slot"],
	"mod_signature": ["flywheel", "Signature mod slot"],
	"dual_wield": ["dual", "Dual wielding"],
}
## Effects with nothing to count.
const PLUS := {
	"max_health": "+%d",
	"magnet": "+%d px",
	"oxygen": "+%d s",
	"stim_cap": "+%d",
	"freebie_grenades": "+%d",
	"freebie_stims": "+%d",
}


static func icon_of(node: UpgradeNode) -> String:
	return LOOKS[node.effect][0]


static func name_of(node: UpgradeNode) -> String:
	return LOOKS[node.effect][1] if LOOKS.has(node.effect) else node.name


## "12 > 16", "+10", "0.60 > 0.55 s", or "" when the name says it all. Once owned
## it says what you have now.
static func value_of(node: UpgradeNode, owned: bool, from: UpgradeBase) -> String:
	if PLUS.has(node.effect):
		return PLUS[node.effect] % roundi(node.amount)
	var now: float = from.now(node.effect)
	var next: float = now + from.step(node)
	match node.effect:
		"pod_slots", "implant_slots":
			return str(roundi(now)) if owned else "%d > %d" % [roundi(now), roundi(next)]
		"minor_discount":
			return (
				"%d parts" % roundi(now)
				if owned
				else "%d > %d parts" % [roundi(now), roundi(next)]
			)
		"dash_cooldown":
			return "%.2f s" % now if owned else "%.2f > %.2f s" % [now, next]
		"stim_heal":
			return "+%d%%" % roundi(node.amount * 100.0)
		"buff_slots":
			return from.next_buffs(owned)
	return ""
