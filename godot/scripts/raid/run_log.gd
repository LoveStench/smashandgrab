class_name RunLog
extends RefCounted
## Dev-only run log for balancing: one CSV row per finished raid (outcome,
## death cause, threat at the end and at its peak, hordes beaten, oxygen left, loot value carried out (0 on
## death) and lost (on death), run length,
## kills, the longest style chain, ammo spent, found (pickups and purchases) and left, bits spent at
## vending machines, and on extraction the pod screen's kept slots and
## recycled bits), and the level: the hulk's name, seed and base threat, or
## "test level" (Stage 4), and the launch (Stage 5): kit (own or freebie),
## bits paid for supplies, the refund and the save slot, and the entry
## (Stage 6): played, skipped or none, and the buffs taken in. Appends;
## writes the header when the file is new. A file with an older header is
## renamed aside (run_log_old_*) and a new one started, so columns never
## misalign.

const PATH := "user://run_log.csv"
const COLUMNS: Array[String] = [
	"finished_at",
	"outcome",
	"cause",
	"threat_pct",
	"peak_threat_pct",
	"hordes_beaten",
	"oxygen_left_s",
	"loot_value",
	"loot_lost",
	"run_s",
	"kills",
	"best_chain",
	"ammo_spent",
	"ammo_found",
	"ammo_left",
	"bits_spent",
	"kept_slots",
	"recycled_bits",
	"level",
	"level_seed",
	"base_threat",
	"kit",
	"supplies_bits",
	"refund_bits",
	"slot",
	"entry",
	"buffs",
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
