class_name RunLog
extends RefCounted
## Dev-only run log for balancing: one CSV row per finished raid (outcome,
## death cause, threat and rank at the end (locked once a life pod is set off),
## peak threat, whether a pod was set off and how long the player stayed after
## it was ready, oxygen left, loot value carried out (0 on death) and lost (on
## death), run length, kills, bits spent at vending machines, and on extraction
## the pod screen's kept slots and recycled bits), and the level: the hulk's
## name, seed and difficulty, or "test level" (Stage 4), and the launch (Stage
## 5): kit (own or freebie), bits paid for supplies, the refund and the save
## slot, and the launch (Draft 50): played or none, and the buffs held at
## the end (with the ones bought at the cannon after START), and the upgrades
## owned with a rough power score (Upgrades.power, Draft 52: to read, never a
## test), and the gear worn, the ritual level and the monster
## parts carried at the end (Draft 59), the nests broken (Draft 106), and the power-ups picked (Draft 68),
## and (Draft 71, RunTally) damage taken by cause, seconds each gun was in hand,
## the second threat reached S, stims and grenades used, and (Draft 86)
## the hulk's machines, their kills and what they did to you, and whether the save
## was ever changed by the debug panel, and the seconds of each of the Scorpion's hunts
## (Draft 108). Appends; writes the header when the file is new. A file with an older
## header is renamed aside (run_log_old_*) and a new one started, so columns
## never misalign.

const PATH := "user://run_log.csv"
const COLUMNS: Array[String] = [
	"finished_at",
	"outcome",
	"cause",
	"threat_pct",
	"rank",
	"peak_threat_pct",
	"pod_started",
	"pod_waited_s",
	"oxygen_left_s",
	"loot_value",
	"loot_lost",
	"run_s",
	"kills",
	"bits_spent",
	"kept_slots",
	"recycled_bits",
	"level",
	"level_seed",
	"difficulty",
	"kit",
	"supplies_bits",
	"refund_bits",
	"slot",
	"entry",
	"buffs",
	"upgrades",
	"power",
	"gear",
	"mods",
	"ritual_level",
	"parts",
	"nests",
	"picks",
	"prize",
	"prize_taken",
	"infestation",
	"machines",
	"machine_kills",
	"machine_damage",
	"captains",
	"damage_taken",
	"gun_seconds",
	"s_at",
	"stims_used",
	"grenades_used",
	"hunts",
	"debug",
]


## Appends `row` (keys from COLUMNS; missing ones are blank). Returns OK or an error.
static func append(row: Dictionary, path: String = PATH) -> Error:
	_set_aside_if_old(path)
	var is_new: bool = not FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.READ_WRITE if not is_new else FileAccess.WRITE,
	)
	if file == null:
		return FileAccess.get_open_error()
	file.seek_end()
	if is_new:
		file.store_line(",".join(COLUMNS))
	var cells := PackedStringArray()
	for column: String in COLUMNS:
		cells.append(str(row.get(column, "")).replace(",", ";"))
	file.store_line(",".join(cells))
	file.close()
	return OK


## Renames `path` aside if its header is not the current one.
static func _set_aside_if_old(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var header: String = file.get_line()
	file.close()
	if header == ",".join(COLUMNS):
		return
	var aside: String = "%s_old_%d.csv" % [path.get_basename(), Time.get_unix_time_from_system()]
	DirAccess.rename_absolute(
		ProjectSettings.globalize_path(path),
		ProjectSettings.globalize_path(aside),
	)
