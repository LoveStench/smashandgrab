class_name RunSummary
extends RefCounted
## The run end panel's text for a finished RaidRun, with the haul carried
## out (extracted) or what was lost (died).

const CAUSES := {
	"swarm": "TORN APART BY THE SWARM",
	"spitter": "KILLED BY SPITTER FIRE",
	"oxygen": "SUFFOCATED",
	"bloater": "BLOWN APART BY A BLOATER",
	"grenade": "CAUGHT IN YOUR OWN GRENADE",
}
## Most item stacks listed in the haul, two to a line (the rest are summed up).
const MAX_ITEMS := 4
const ITEMS_PER_LINE := 2


## `haul` and `catalog` add the haul section; `value` is the haul's value
## when the run ended (a death has already emptied the haul).
static func text(
	run: RaidRun,
	haul: RaidHaul = null,
	catalog: ItemCatalog = null,
	value: int = 0,
) -> String:
	var title: String = "EXTRACTED" if run.outcome == "extracted" else CAUSES.get(run.cause, "DEAD")
	var whole: int = floori(run.seconds)
	var lines: PackedStringArray = [
		title,
		"",
		"Time  %d:%02d" % [whole / 60, whole % 60],
		"Kills  %d" % run.kills,
		"Threat  %d%%" % roundi(run.threat.value),
		"Oxygen left  %ds" % roundi(run.oxygen.seconds_left),
	]
	if haul != null:
		lines.append("")
		lines.append_array(haul_lines(run.outcome == "extracted", haul, catalog, value))
	lines.append_array(PackedStringArray(["", "E  raid again"]))
	return "\n".join(lines)


## What you carry out, or that it was all lost.
static func haul_lines(
	extracted: bool,
	haul: RaidHaul,
	catalog: ItemCatalog,
	value: int,
) -> PackedStringArray:
	if not extracted:
		return PackedStringArray(["Haul LOST  (worth %d)" % value])
	var lines := PackedStringArray(["Haul  %d bits, worth %d" % [haul.bits, value]])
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
