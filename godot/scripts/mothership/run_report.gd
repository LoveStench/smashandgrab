class_name RunReport
extends RefCounted
## What the deck's receipt says about the run that just ended (Draft 70): how it
## ended, the bits, and what came home or was lost. Main fills it as the result is
## written. Pure.

const HEADS := {
	"swarm": "TORN APART",
	"spitter": "SPAT TO DEATH",
	"oxygen": "SUFFOCATED",
	"marked": "STOOD ON THE MARK",
	"bloater": "BLOWN APART",
	"grenade": "OWN GRENADE",
	"rocket": "OWN ROCKET",
	"abandoned": "WALKED OUT",
}

var extracted: bool = false
var cause: String = ""
var seconds: int = 0
var kills: int = 0
## The rank letter when you left, and the best of the run.
var rank: String = "C"
var best_rank: String = "C"
## Bits carried out, or lost.
var bits: int = 0
var refund: int = 0
var recycled: int = 0
## Things that came home in the pod, or were lost with you.
var things: int = 0
## The ids of what came home, or of what a death took: your own kit, else what you
## carried.
var item_ids := PackedStringArray()
## [quest name, "+88"] for each quest the run moved.
var quests: Array[PackedStringArray] = []


## The facts in a finished run's `result`; `raid_def` turns threat into a rank.
static func of(result: RaidResult, raid_def: RaidDef) -> RunReport:
	var made := RunReport.new()
	var row: Dictionary = result.log_row
	made.extracted = result.extracted()
	made.cause = str(row.get("cause", ""))
	made.seconds = int(row.get("run_s", 0))
	made.kills = int(row.get("kills", 0))
	var meter := ThreatMeter.new(raid_def)
	made.rank = ThreatMeter.RANKS[meter.rank_at(float(row.get("threat_pct", 0.0)))]
	made.best_rank = ThreatMeter.RANKS[meter.rank_at(float(row.get("peak_threat_pct", 0.0)))]
	var haul: RaidHaul = result.haul if made.extracted else result.lost
	made.bits = haul.bits
	made.things = haul.item_count()
	made.item_ids = PackedStringArray(haul.items.keys())
	return made


## What it was, best first, each thing once, for the row of pictures.
func best_items(catalog: ItemCatalog) -> Array[ItemDef]:
	var found: Array[ItemDef] = []
	for id: String in item_ids:
		var item: ItemDef = catalog.item(id)
		if item != null and not item.is_run_power() and not found.has(item):
			found.append(item)
	found.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			return a.recycle_bits > b.recycle_bits if a.tier == b.tier else a.tier > b.tier,
	)
	return found


## Ids of your own guns, mods and gear in `kit` (none with the freebie).
static func ids_of(kit: RunKit) -> PackedStringArray:
	var ids := PackedStringArray()
	if kit == null or kit.freebie:
		return ids
	for thing: PodSlot in kit.guns + kit.gear:
		if thing != null:
			ids.append(thing.item_id)
			ids.append_array(thing.fitted())
	return ids


## The big words on the receipt.
func head() -> String:
	return "RANK %s" % rank if extracted else str(HEADS.get(cause, "WRITTEN OFF"))


func total() -> int:
	return bits + recycled + refund if extracted else -bits


func total_text() -> String:
	var sum: int = total()
	return ("+" if sum > 0 else "") + MothershipScreen.group(sum)
