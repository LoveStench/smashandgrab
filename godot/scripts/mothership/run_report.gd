class_name RunReport
extends RefCounted
## What HOME AGAIN says about the run that just ended (Draft 67): the facts and
## the receipt's lines. Main fills it as the result is written. Pure.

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
const THANKS := "Thank you for looting with us."
const SORRY := "No refunds. No survivors. Keep this receipt."
const MOST_LOST := 6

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
## Names of your own guns and gear a death took.
var lost := PackedStringArray()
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
	return made


## Your own guns, mods and gear in `kit`, by name (none with the freebie).
static func names_of(kit: RunKit, catalog: ItemCatalog) -> PackedStringArray:
	var names := PackedStringArray()
	if kit == null or kit.freebie:
		return names
	for gun: PodSlot in kit.guns:
		if gun != null:
			names.append(catalog.item(gun.item_id).name + (" x2" if gun.off_hand != null else ""))
			names.append_array(ModText.names(gun, catalog))
	for piece: PodSlot in kit.gear:
		if piece != null:
			names.append(catalog.item(piece.item_id).name)
	return names


func sign_text() -> String:
	return "HOME AGAIN" if extracted else "WRITTEN OFF"


## The big words on the receipt.
func head() -> String:
	return "RANK %s" % rank if extracted else str(HEADS.get(cause, "WRITTEN OFF"))


## Each row is [what, how much].
func rows() -> Array[PackedStringArray]:
	var made: Array[PackedStringArray] = []
	if extracted:
		made.append(_row("Bits carried", bits))
		if recycled > 0:
			made.append(_row("Recycled", recycled))
		if refund > 0:
			made.append(_row("Supplies refunded", refund))
		made.append(_row("Things kept", things))
		made.append(_row("Kills", kills))
		made.append_array(quests)
		return made
	made.append(PackedStringArray(["Time", HulkReadout.clock(seconds)]))
	made.append(_row("Kills", kills))
	made.append(PackedStringArray(["Best rank", best_rank]))
	made.append(_row("Bits lost", bits))
	made.append(_row("Things lost", things))
	return made


func total() -> int:
	return bits + recycled + refund if extracted else -bits


func total_text() -> String:
	var sum: int = total()
	return ("+" if sum > 0 else "") + MothershipScreen.group(sum)


func foot() -> String:
	if extracted:
		return THANKS
	if lost.is_empty():
		return "The kit was free. " + SORRY
	var shown: String = ", ".join(lost.slice(0, MOST_LOST))
	if lost.size() > MOST_LOST:
		shown += " and %d more" % (lost.size() - MOST_LOST)
	return "Lost: %s. %s" % [shown, SORRY]


static func _row(what: String, value: int) -> PackedStringArray:
	return PackedStringArray([what, MothershipScreen.group(value)])
