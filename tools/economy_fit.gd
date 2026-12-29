extends RefCounted
## Plays each extracted run of the run logs again in the model (dev balance
## tool): same difficulty, seconds, infestation and prize, many times over, and
## prints the model's kills and loot beside the real ones. Read-only. Run it
## after a playtest and change the constants in economy_raid.gd until the last
## lines are near 1:
##   & $env:GODOT_BIN --headless --path godot -s ../tools/economy_model.gd -- fit 2026-12-28
## The date is the first day to read: a log from an older build fits nothing.

const FOLDER := "user://"
const REPLAYS := 8
const FEW_UPGRADES := 10

var _raids: RefCounted


func report(since: String) -> void:
	var here: String = (get_script() as GDScript).resource_path.get_base_dir()
	_raids = load(here.path_join("economy_raid.gd")).new(1)
	var sums: Dictionary[String, PackedFloat32Array] = { }
	print("when              difficulty kit  secs |  kills  model |   loot  model")
	for row: Dictionary in _rows():
		if str(row["finished_at"]) >= since and not _is_debug(row):
			_survival(sums, row)
			if row["outcome"] == "extracted" and float(row["run_s"]) >= 45.0:
				_replay(sums, row)
	for name: String in sums:
		var total: float = 0.0
		for value: float in sums[name]:
			total += value
		var mean: float = total / sums[name].size()
		var shown: float = mean if name.begins_with("survived") else exp(mean)
		print("%-32s %5.2f  (%d runs)" % [name, shown, sums[name].size()])


func _replay(sums: Dictionary[String, PackedFloat32Array], row: Dictionary) -> void:
	var kit: float = _kit(row)
	var pod: float = GameData.raid().pod_seconds + float(row["pod_waited_s"])
	var setup := {
		"kit": kit,
		"seconds": maxi(roundi(float(row["run_s"]) - pod), 5),
		"pod_seconds": roundi(pod),
		"infestation": str(row.get("infestation", "")),
		"prize": str(row.get("prize", "")),
		"prize_taken": str(row.get("prize_taken", "0")).to_int(),
	}
	var kills: float = 0.0
	var loot: float = 0.0
	var difficulty: DifficultyDef = _difficulty(row)
	for k: int in REPLAYS:
		var run: Dictionary = _raids.play(difficulty, setup)
		kills += float(run["kills"]) / REPLAYS
		loot += _raids.worth(run) / REPLAYS
	print(
		"%s %-10s %.1f %5.0f | %6s %6.0f | %6s %6.0f"
		% [
			str(row["finished_at"]).left(16),
			difficulty.id,
			kit,
			float(row["run_s"]),
			row["kills"],
			kills,
			row["loot_value"],
			loot,
		]
	)
	var name: String = "epic kit" if kit >= 1.0 else "starting kit"
	_add(sums, "model / real kills, " + name, log(kills / maxf(float(row["kills"]), 1.0)))
	_add(sums, "model / real loot, " + name, log(loot / maxf(float(row["loot_value"]), 1.0)))


func _survival(sums: Dictionary[String, PackedFloat32Array], row: Dictionary) -> void:
	var name: String = "epic kit" if _kit(row) >= 1.0 else "starting kit"
	var lived: float = 1.0 if row["outcome"] == "extracted" else 0.0
	_add(sums, "survived %s, %s" % [_difficulty(row).id, name], lived)


## Played on a save the debug panel had changed. Logs from before Draft 71 do
## not say, but nobody owns a full epic kit with next to no upgrades.
func _is_debug(row: Dictionary) -> bool:
	if row.has("debug"):
		return row["debug"] == "true"
	return _kit(row) >= 1.0 and str(row.get("upgrades", "0")).to_int() < FEW_UPGRADES


## 1 for a kit with at least four epic pieces, else 0.
func _kit(row: Dictionary) -> float:
	return 1.0 if str(row.get("gear", "")).count("_epic") >= 4 else 0.0


func _difficulty(row: Dictionary) -> DifficultyDef:
	for difficulty: DifficultyDef in _raids.difficulties:
		if difficulty.name == row["difficulty"]:
			return difficulty
	return _raids.difficulties[0]


func _add(sums: Dictionary[String, PackedFloat32Array], name: String, value: float) -> void:
	var values: PackedFloat32Array = sums.get(name, PackedFloat32Array())
	values.append(value)
	sums[name] = values


## Every row of every run log, old headers included.
func _rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for file_name: String in DirAccess.get_files_at(FOLDER):
		if not file_name.begins_with("run_log") or not file_name.ends_with(".csv"):
			continue
		var file: FileAccess = FileAccess.open(FOLDER.path_join(file_name), FileAccess.READ)
		var header: PackedStringArray = file.get_csv_line()
		while not file.eof_reached():
			var cells: PackedStringArray = file.get_csv_line()
			if cells.size() != header.size():
				continue
			var row: Dictionary = { }
			for k: int in header.size():
				row[header[k]] = cells[k]
			if row.has("difficulty") and str(row["difficulty"]) != "":
				rows.append(row)
	rows.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return str(a["finished_at"]) < str(b["finished_at"]),
	)
	return rows
