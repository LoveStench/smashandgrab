class_name RunSummary
extends RefCounted
## The run end panel's text for a finished RaidRun, with the haul carried
## out (extracted: bits and items apart, as on the HUD) or what was lost
## (died: one LOST line in red). The text is BBCode for the panel's
## RichTextLabel; haul_lines() is plain.

const CAUSES := {
	"swarm": "TORN APART BY THE SWARM",
	"spitter": "KILLED BY SPITTER FIRE",
	"oxygen": "SUFFOCATED",
	"marked": "STOOD ON THE MARK",
	"bloater": "BLOWN APART BY A BLOATER",
	"grenade": "CAUGHT IN YOUR OWN GRENADE",
	"rocket": "CAUGHT IN YOUR OWN ROCKET",
	"hauler": "HIT BY A TRAIN",
	"fire_pipe": "COOKED BY A FIRE PIPE",
	"arc_coil": "FRIED BY AN ARC COIL",
	"maw": "CHEWED UP",
	"boom": "MOWN DOWN",
	"abandoned": "ABANDONED",
}
## Most item stacks listed in the haul, two to a line (the rest are summed up).
const MAX_ITEMS := 4
const ITEMS_PER_LINE := 2
## The LOST line on death: a red dark enough to read on the receipt.
const LOST_COLOR := UiStyle.PAPER_WARN


## `haul` (what was carried when the run ended, kept before a death empties
## it), `catalog` and `worth` (the items' recycle value) add the haul section.
static func text(
	run: RaidRun,
	haul: RaidHaul = null,
	catalog: ItemCatalog = null,
	worth: int = 0,
	next: String = "F  raid again",
	gun_lost: String = "",
	quests := PackedStringArray(),
) -> String:
	var title: String = "EXTRACTED" if run.outcome == "extracted" else CAUSES.get(run.cause, "DEAD")
	var whole: int = floori(run.seconds)
	var lines: PackedStringArray = [
		title,
		"",
		"Time  %d:%02d" % [whole / 60, whole % 60],
		"Kills  %d" % run.kills,
		"Rank  %s, threat %d%%" % [run.threat.letter(), roundi(run.threat.value)],
		"Oxygen left  %ds" % roundi(run.oxygen.seconds_left),
	]
	if not gun_lost.is_empty() and run.outcome != "extracted":
		lines.append("")
		lines.append(
			"[color=#%s]LOST  %s (your gun)[/color]" % [LOST_COLOR.to_html(false), gun_lost]
		)
	if haul != null:
		var extracted: bool = run.outcome == "extracted"
		var haul_section: PackedStringArray = haul_lines(extracted, haul, catalog, worth)
		if not extracted:
			haul_section[0] = "[color=#%s]%s[/color]" % [LOST_COLOR.to_html(false), haul_section[0]]
		lines.append("")
		lines.append_array(haul_section)
	if not quests.is_empty():
		lines.append("")
		lines.append_array(quests)
	lines.append_array(PackedStringArray(["", next]))
	return "\n".join(lines)


## What you carry out (bits, then items with their worth), or what was lost.
static func haul_lines(
	extracted: bool,
	haul: RaidHaul,
	catalog: ItemCatalog,
	worth: int,
) -> PackedStringArray:
	var count: int = haul.item_count()
	if not extracted:
		if haul.is_empty():
			return PackedStringArray(["Nothing carried"])
		return PackedStringArray(["LOST  %d bits, %d items (worth %d)" % [haul.bits, count, worth]])
	var lines := PackedStringArray(["Bits  %d" % haul.bits])
	lines.append("Items  %d, worth %d" % [count, worth] if count > 0 else "Items  none")
	var ids: Array[String] = haul.items.keys()
	var entries := PackedStringArray()
	for k: int in mini(ids.size(), MAX_ITEMS):
		var def: ItemDef = catalog.item(ids[k]) if catalog != null else null
		entries.append("%s x%d" % [def.name if def != null else ids[k], haul.items[ids[k]]])
	for k: int in range(0, entries.size(), ITEMS_PER_LINE):
		lines.append("   ".join(entries.slice(k, k + ITEMS_PER_LINE)))
	if ids.size() > MAX_ITEMS:
		lines.append("+%d more" % (ids.size() - MAX_ITEMS))
	return lines
