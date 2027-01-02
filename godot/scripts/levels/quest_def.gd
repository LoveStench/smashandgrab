class_name QuestDef
extends RefCounted
## A quest from data/quests. Stage 4 has one dev quest (plan D9): recover the
## flight recorder from a black-box room in Industrial. Its room is a quest
## chunk naming this quest; the generator places it in every hulk that has
## the quest's biome while the quest is open, and the hulk offer always
## includes that biome. `status` is the quest's state in a new game; a save
## keeps each quest's own state (Profile.quests). Stage 5 (Draft 32, D8):
## the reward (bits, and items that go to the stash or the claim queue), the
## NPC who gives it and the NPC's lines on CREW.

const STATUSES: Array[String] = ["active", "inactive"]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"status": { "type": TYPE_STRING, "values": STATUSES },
	"item": { "type": TYPE_STRING },
	"biome": { "type": TYPE_STRING },
	"giver": { "type": TYPE_STRING, "optional": true },
	"reward_bits": { "type": TYPE_INT, "min": 0.0, "max": 100000.0, "optional": true },
	"reward_items": { "type": TYPE_DICTIONARY, "optional": true },
	"line_available": { "type": TYPE_STRING, "optional": true },
	"line_open": { "type": TYPE_STRING, "optional": true },
	"line_ready": { "type": TYPE_STRING, "optional": true },
	"line_done": { "type": TYPE_STRING, "optional": true },
	"talk": { "type": TYPE_ARRAY, "min_items": 1, "optional": true },
	"room": { "type": TYPE_STRING, "optional": true },
	"after": { "type": TYPE_STRING, "optional": true },
}

var id: String = ""
var name: String = ""
var status: String = "inactive"
## The quest item lying in the quest room.
var item: String = ""
## The biome whose levels hold the quest room.
var biome: String = ""
## The NPC (data/npcs) who gives the quest.
var giver: String = ""
## Paid at the hand-in: bits to the pool, items (id -> count) to the stash.
var reward_bits: int = 0
var reward_items: Dictionary = { }
## The giver's lines: the pitch while available (before ACCEPT), while open,
## once the item is in the stash, once done.
var line_available: String = ""
var line_open: String = ""
var line_ready: String = ""
var line_done: String = ""
## What they say at the hand-in, a line at a time (Draft 94); none uses line_ready.
var talk: Array = []
## What the quest room is called on the quest card ("black-box room").
var room: String = ""
## The giver's own side quest that must be handed in before this is on offer
## ("" for none): a giver has one paper on the board at a time.
var after: String = ""


static func from_dict(data: Dictionary) -> QuestDef:
	var def := QuestDef.new()
	DataSchema.apply(def, data)
	return def


func is_active() -> bool:
	return status == "active"


## Problems with the reward's numbers (counts must be whole and positive).
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var items: Variant = data.get("reward_items", { })
	if typeof(items) != TYPE_DICTIONARY:
		return problems
	for item_id: Variant in items:
		var count: Variant = items[item_id]
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or int(count) < 1 or count != int(count):
			problems.append("reward_items '%s' must be a whole number of at least 1" % item_id)
	return problems
