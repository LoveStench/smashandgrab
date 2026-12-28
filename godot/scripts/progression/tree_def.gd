class_name TreeDef
extends RefCounted
## One NPC's upgrade tree from data/trees/<id>.json: its nodes tier
## by tier, bought in any order inside an open tier. Tier 1 is open from the start; each quest of the NPC's side
## line opens the next tier.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"order": { "type": TYPE_INT, "min": 1.0, "max": 100.0 },
	"npc": { "type": TYPE_STRING },
	"nodes": { "type": TYPE_ARRAY, "min_items": 1 },
}

var id: String = ""
## The NPC's place among the crew.
var order: int = 1
var npc: String = ""
var nodes: Array[UpgradeNode] = []


static func from_dict(data: Dictionary) -> TreeDef:
	var tree := TreeDef.new()
	tree.id = str(data.get("id", ""))
	tree.order = int(data.get("order", 1))
	tree.npc = str(data.get("npc", ""))
	for entry: Variant in data.get("nodes", []):
		if entry is Dictionary:
			tree.nodes.append(UpgradeNode.from_dict(entry))
	return tree


## Problems inside one tree file: each node's fields and effect, tiers that
## never go back down, and exactly one big unlock.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var last_tier: int = 1
	var big: int = 0
	for entry: Variant in data.get("nodes", []):
		if not entry is Dictionary:
			problems.append("a node is not an object")
			continue
		var where: String = "node '%s'" % entry.get("id", "")
		for problem: String in DataSchema.validate(entry, UpgradeNode.SCHEMA):
			problems.append("%s: %s" % [where, problem])
		if not UpgradeNode.EFFECTS.has(str(entry.get("effect", ""))):
			problems.append("%s: unknown effect '%s'" % [where, entry.get("effect", "")])
		var tier: int = int(entry.get("tier", 1))
		if tier < last_tier:
			problems.append("%s: tier %d comes after tier %d" % [where, tier, last_tier])
		last_tier = tier
		big += 1 if bool(entry.get("big", false)) else 0
		problems.append_array(check_parts(entry.get("parts", { }), where))
	if big != 1:
		problems.append("a tree has one big unlock (this has %d)" % big)
	return problems


## Counts in a parts dictionary must be whole numbers of at least 1.
static func check_parts(parts: Variant, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if not parts is Dictionary:
		return problems
	for part: Variant in parts:
		var count: Variant = parts[part]
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or int(count) < 1 or count != int(count):
			problems.append("%s: part '%s' must be a whole number of at least 1" % [where, part])
	return problems
