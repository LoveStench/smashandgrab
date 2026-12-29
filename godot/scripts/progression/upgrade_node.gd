class_name UpgradeNode
extends RefCounted
## One upgrade in an NPC's tree (DESIGN §7, Drafts 51 and 52): its tier, its
## price in bits and components, and the one effect it adds to. Effects are
## summed over every node owned (Upgrades), so a node says what it adds, not
## what the total becomes.

## Everything an upgrade can change: effect -> what `amount` counts.
const EFFECTS := {
	"pod_slots": "slots",
	"readout_enemies": "on",
	"readout_elites": "on",
	"readout_nests": "on",
	"readout_loot": "on",
	"buff_slots": "slots",
	"minor_discount": "parts",
	"max_health": "health",
	"dash_cooldown": "seconds off",
	"dash_charges": "charges",
	"magnet": "pixels",
	"oxygen": "seconds",
	"stim_heal": "share",
	"stim_cap": "stims",
	"bench": "on",
	"freebie_grenades": "grenades",
	"freebie_stims": "stims",
	"freebie_shotgun": "on",
	"flesh_blueprints": "on",
	"implant_slots": "sockets",
	"mod_feed": "on",
	"mod_utility": "on",
	"mod_signature": "on",
	"dual_wield": "on",
}
const TIERS := 5
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"tier": { "type": TYPE_INT, "min": 1.0, "max": TIERS },
	"bits": { "type": TYPE_INT, "min": 0.0, "max": 100000.0 },
	"parts": { "type": TYPE_DICTIONARY },
	"effect": { "type": TYPE_STRING },
	"amount": { "type": TYPE_FLOAT, "min": 0.001, "max": 10000.0 },
	"big": { "type": TYPE_BOOL, "optional": true },
}

var id: String = ""
var name: String = ""
var tier: int = 1
var bits: int = 0
## Component id -> count.
var parts: Dictionary = { }
var effect: String = ""
var amount: float = 0.0
## The tree's one big unlock.
var big: bool = false


static func from_dict(data: Dictionary) -> UpgradeNode:
	var node := UpgradeNode.new()
	DataSchema.apply(node, data)
	return node
