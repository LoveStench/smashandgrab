class_name ProgressionDef
extends RefCounted
## The progression numbers in data/progression.json (Drafts 51 and 52).

const SCHEMA := {
	"max_story_items": { "type": TYPE_INT, "min": 1.0, "max": 20.0 },
	"start_buff_bits": { "type": TYPE_INT, "min": 0.0, "max": 10000.0 },
	"start_buffs": { "type": TYPE_ARRAY, "min_items": 1 },
	"loot_per_room": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0 },
	"loot_spread": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.9 },
}

## The most story items one quest may ask for in a run, so they always fit a
## new pod (owner, Draft 52: 3 for now; a quest may span biomes).
var max_story_items: int = 3
## Bits for each run-start buff.
var start_buff_bits: int = 60
## The buff ids each slot the Spacers sell brings with it, slot 1 first.
var start_buffs: Array = []
## The readout's loot estimate: value per room at no loot bonus, and how wide
## the range either side of it is. Set by eye from the dev run log.
var loot_per_room: float = 45.0
var loot_spread: float = 0.3


static func from_dict(data: Dictionary) -> ProgressionDef:
	var def := ProgressionDef.new()
	DataSchema.apply(def, data)
	return def


## The buff ids on the rack with `slots` slots bought.
func stock(slots: int) -> PackedStringArray:
	var ids := PackedStringArray()
	for k: int in mini(slots, start_buffs.size()):
		ids.append_array(PackedStringArray(start_buffs[k]))
	return ids


## Every buff the rack can hold, in order.
func all_buffs() -> PackedStringArray:
	return stock(start_buffs.size())


## Problems against the buffs that exist and the new pod's size.
static func cross_check(
	data: Dictionary,
	buff_ids: PackedStringArray,
	pod_slots: int,
) -> PackedStringArray:
	var problems := PackedStringArray()
	var seen := PackedStringArray()
	for group: Variant in data.get("start_buffs", []):
		if not group is Array:
			problems.append("start_buffs must be a list of lists")
			continue
		for id: Variant in group:
			if not buff_ids.has(str(id)):
				problems.append("start_buffs '%s' has no buff file" % id)
			if seen.has(str(id)):
				problems.append("start_buffs lists '%s' twice" % id)
			seen.append(str(id))
	if int(data.get("max_story_items", 0)) > pod_slots:
		problems.append("max_story_items does not fit the %d-slot pod" % pod_slots)
	return problems
