class_name RunLog
extends RefCounted
## Dev-only run log for balancing: one CSV row per finished raid (outcome,
## death cause, threat at the end, oxygen left, loot value, run length,
## kills). Appends; writes the header when the file is new.

const PATH := "user://run_log.csv"
const COLUMNS: Array[String] = [
	"finished_at",
	"outcome",
	"cause",
	"threat_pct",
	"oxygen_left_s",
	"loot_value",
	"run_s",
	"kills",
]


## Appends `row` (keys from COLUMNS; missing ones are blank). Returns OK or an error.
static func append(row: Dictionary, path: String = PATH) -> Error:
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
