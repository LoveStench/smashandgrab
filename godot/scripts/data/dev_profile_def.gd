class_name DevProfileDef
extends RefCounted
## A ready-made debug profile from data/dev_profiles/ (F9 on the mothership):
## the bits, guns, stash items and quest states to start testing from.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"bits": { "type": TYPE_INT, "min": 0.0, "max": 1000000.0 },
	"gun": { "type": TYPE_STRING, "optional": true },
	"second_gun": { "type": TYPE_STRING, "optional": true },
	"gear": { "type": TYPE_ARRAY, "optional": true },
	"gear_lines": { "type": TYPE_ARRAY, "optional": true },
	"rack": { "type": TYPE_BOOL, "optional": true },
	"items": { "type": TYPE_DICTIONARY },
	"quests": { "type": TYPE_DICTIONARY },
	"all_upgrades": { "type": TYPE_BOOL, "optional": true },
	"upgrades": { "type": TYPE_ARRAY, "optional": true },
	"ritual_level": { "type": TYPE_INT, "min": 0.0, "max": 20.0, "optional": true },
}

var id: String = ""
var name: String = ""
var bits: int = 0
## The two loadout guns ("" for none; no first gun means the freebie kit).
var gun: String = ""
var second_gun: String = ""
## Gear worn, in GearRules' order (helmet, armour, gauntlets, boots, implants).
var gear: Array = []
## Each worn piece's lines at the top grade, or none to roll them.
var gear_lines: Array = []
## The gear stands in the fabricator, and what you wear are copies of it.
var rack: bool = false
## Item id to amount, and quest id to state.
var items: Dictionary = { }
var quests: Dictionary = { }
## Every upgrade owned, every side quest done and every blueprint learned.
var all_upgrades: bool = false
## Single upgrades owned, by node id, when it is not all of them.
var upgrades: Array = []
var ritual_level: int = 0


static func from_dict(data: Dictionary) -> DevProfileDef:
	var def := DevProfileDef.new()
	DataSchema.apply(def, data)
	return def
