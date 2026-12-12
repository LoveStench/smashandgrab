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
	"entries_finished": { "type": TYPE_INT, "min": 0.0, "max": 1000.0 },
	"items": { "type": TYPE_DICTIONARY },
	"quests": { "type": TYPE_DICTIONARY },
}

var id: String = ""
var name: String = ""
var bits: int = 0
## The two loadout guns ("" for none; no first gun means the freebie kit).
var gun: String = ""
var second_gun: String = ""
## 1 or more lets Space skip the entry.
var entries_finished: int = 0
## Item id to amount, and quest id to state.
var items: Dictionary = { }
var quests: Dictionary = { }


static func from_dict(data: Dictionary) -> DevProfileDef:
	var def := DevProfileDef.new()
	DataSchema.apply(def, data)
	return def
