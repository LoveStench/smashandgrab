class_name TestProgress
extends RefCounted
## A small tree, line and radiant with round numbers, so progression tests do
## not change when data/ is tuned.

const NPC := "npc"


static func node(
	id: String,
	tier: int,
	effect: String,
	amount: float,
	bits: int = 10,
) -> UpgradeNode:
	return UpgradeNode.from_dict(
		{
			"id": id,
			"name": id,
			"tier": tier,
			"bits": bits,
			"parts": { "scrap_plating": 2 },
			"effect": effect,
			"amount": amount,
		}
	)


## Two tier 1 nodes and one in tier 2, one side quest (20 kills), one radiant.
static func content() -> ProgressionContent:
	var made := ProgressionContent.new()
	var tree := TreeDef.new()
	tree.id = "tree"
	tree.npc = NPC
	tree.nodes = [
		node("a", 1, "max_health", 10.0),
		node("b", 1, "pod_slots", 4.0),
		node("c", 2, "max_health", 5.0),
	]
	made.trees = [tree]
	made.side_quests = [quest({ "kind": "kill", "count": 20 }, "first", 1)]
	made.radiants = [radiant()]
	return made


static func quest(objective: Dictionary, id: String = "quest", order: int = 1) -> SideQuestDef:
	return SideQuestDef.from_dict(
		{
			"id": id,
			"npc": NPC,
			"order": order,
			"name": id,
			"text": id,
			"objective": objective,
			"line_open": "open",
			"line_ready": "ready",
			"line_done": "done",
		}
	)


static func radiant() -> RadiantDef:
	return RadiantDef.from_dict(
		{
			"id": "jobs",
			"npc": NPC,
			"line_open": "open",
			"line_ready": "ready",
			"templates": [
				{
					"name": "Kills",
					"text": "Kill {count} with the {value}",
					"objective": { "kind": "kill" },
					"counts": [5, 10],
					"bits": [50, 100],
					"parts": { "scrap_plating": 3 },
					"vary": { "field": "weapon", "values": ["smg", "rifle"] },
				},
				{
					"name": "Out",
					"text": "Extract {count} times",
					"objective": { "kind": "extract" },
					"counts": [2],
					"bits": [80],
					"parts": { "servo_motor": 1 },
				},
			],
		}
	)


## A new game with `bits` and `items` (id -> count) in the stash.
static func profile(bits: int = 0, items: Dictionary = { }) -> Profile:
	var made: Profile = Profile.new_game(1, PackedStringArray(), 7)
	made.bit_pool.bits = bits
	for id: String in items:
		ProfileDebug.add_item(made, id, int(items[id]), GameData.catalog())
	return made
