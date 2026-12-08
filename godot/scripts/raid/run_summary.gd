class_name RunSummary
extends RefCounted
## The run end panel's text for a finished RaidRun.

const CAUSES := {
	"swarm": "TORN APART BY THE SWARM",
	"spitter": "KILLED BY SPITTER FIRE",
	"oxygen": "SUFFOCATED",
	"bloater": "BLOWN APART BY A BLOATER",
}


static func text(run: RaidRun) -> String:
	var title: String = "EXTRACTED" if run.outcome == "extracted" else CAUSES.get(run.cause, "DEAD")
	var whole: int = floori(run.seconds)
	var lines: PackedStringArray = [
		title,
		"",
		"Time  %d:%02d" % [whole / 60, whole % 60],
		"Kills  %d" % run.kills,
		"Threat  %d%%" % roundi(run.threat.value),
		"Oxygen left  %ds" % roundi(run.oxygen.seconds_left),
		"",
		"E  raid again",
	]
	return "\n".join(lines)
