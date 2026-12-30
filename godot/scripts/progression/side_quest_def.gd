class_name SideQuestDef
extends RefCounted
## One quest of an NPC's side line (data/side_quests), or a radiant quest
## rolled from a template (RadiantDef). Unlike the story quests (QuestDef) it
## has no room and no hand-in item: its objective is watched by QuestTracker.
## Finishing quest n of a line opens tier n+1 of the NPC's tree.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"npc": { "type": TYPE_STRING },
	"order": { "type": TYPE_INT, "min": 1.0, "max": UpgradeNode.TIERS },
	"name": { "type": TYPE_STRING },
	"text": { "type": TYPE_STRING },
	"objective": { "type": TYPE_DICTIONARY },
	"opens": { "type": TYPE_STRING, "optional": true },
	"note": { "type": TYPE_STRING, "optional": true },
	"line_open": { "type": TYPE_STRING },
	"line_ready": { "type": TYPE_STRING },
	"line_done": { "type": TYPE_STRING },
	"talk": { "type": TYPE_ARRAY, "min_items": 1, "optional": true },
	"gives_upgrade": { "type": TYPE_STRING, "optional": true },
	"gives_items": { "type": TYPE_DICTIONARY, "optional": true },
	"reward_items": { "type": TYPE_DICTIONARY, "optional": true },
}

var id: String = ""
var npc: String = ""
## Its place in the line, from 1 (0 for a radiant quest).
var order: int = 0
var name: String = ""
## The objective in words, for the card.
var text: String = ""
var objective := ObjectiveDef.new()
## What it opens, for an NPC with no tree ("" says the next tier), and a hint
## under the objective.
var opens: String = ""
var note: String = ""
## The NPC's lines: the pitch and while it is open, once it is met, and after.
var line_open: String = ""
var line_ready: String = ""
var line_done: String = ""
## What they say at the hand-in, a line at a time (Draft 94); none uses line_ready.
var talk: Array = []
## What you get when you take it: an upgrade's id, and item id -> count.
var gives_upgrade: String = ""
var gives_items: Dictionary = { }
## Radiant quests pay; the side line pays by opening a tier, and may add things.
var reward_bits: int = 0
var reward_items: Dictionary = { }


static func from_dict(data: Dictionary) -> SideQuestDef:
	var def := SideQuestDef.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("objective")
	DataSchema.apply(def, plain)
	if data.get("objective") is Dictionary:
		def.objective = ObjectiveDef.from_dict(data["objective"])
	return def


func is_radiant() -> bool:
	return order == 0
