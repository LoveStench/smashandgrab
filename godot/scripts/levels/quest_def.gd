class_name QuestDef
extends RefCounted
## A quest from data/quests. Stage 4 has one dev quest (plan D9): recover the
## flight recorder from a black-box room in Industrial. Its room is a quest
## chunk naming this quest; the generator places it in every hulk that has
## the quest's biome, and the hulk offer always includes that biome. Quest
## progress, rewards and the quest board come with Stage 5.

const STATUSES: Array[String] = ["active", "inactive"]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"status": { "type": TYPE_STRING, "values": STATUSES },
	"item": { "type": TYPE_STRING },
	"biome": { "type": TYPE_STRING },
}

var id: String = ""
var name: String = ""
var status: String = "inactive"
## The quest item lying in the quest room.
var item: String = ""
## The biome whose levels hold the quest room.
var biome: String = ""


static func from_dict(data: Dictionary) -> QuestDef:
	var def := QuestDef.new()
	DataSchema.apply(def, data)
	return def


func is_active() -> bool:
	return status == "active"
