class_name SaleLines
extends RefCounted
## The recycler's receipt: one line for each kind of item in it, with how many
## and what they bring, in the order the filters list them. Pure.

const PLURALS := {
	"component": "Parts",
	"weapon": "Weapons",
	"gear": "Gear",
	"mod": "Mods",
	"implant": "Implants",
	"blueprint": "Blueprints",
	"quest_story": "Bounty items",
	"monster_part": "Monster parts",
}
const FOOT := "No refunds. No survivors. Keep this receipt."


## [["Parts x12", "24"], ...] for what is in the recycler.
static func rows(sort: PodSort) -> Array[PackedStringArray]:
	var counts: Dictionary[String, int] = { }
	var values: Dictionary[String, int] = { }
	for found: PodSlot in sort.in_place(PodSort.RECYCLER):
		var kind: String = ItemLook.category(sort.catalog.item(found.item_id))
		counts[kind] = counts.get(kind, 0) + found.count
		values[kind] = values.get(kind, 0) + sort.value_of(found)
	var made: Array[PackedStringArray] = []
	for kind: String in PLURALS:
		if counts.has(kind):
			var what: String = "%s x%d" % [PLURALS[kind], counts[kind]]
			made.append(PackedStringArray([what, str(values[kind])]))
	return made


static func total(sort: PodSort) -> String:
	return "+" + MothershipScreen.group(sort.recycle_value())
