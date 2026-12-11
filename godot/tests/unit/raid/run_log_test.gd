extends GdUnitTestSuite

const PATH := "user://test_run_log.csv"


func before_test() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_test() -> void:
	before_test()


func test_run_log_new_file_gets_header_and_row() -> void:
	assert_int(RunLog.append({ "outcome": "died", "cause": "oxygen", "kills": 12 }, PATH)).is_equal(
		OK
	)
	var lines: PackedStringArray = FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[0]).starts_with("finished_at,outcome,cause")
	assert_str(lines[1]).contains(",died,oxygen,")


func test_run_log_appends_without_second_header() -> void:
	RunLog.append({ "outcome": "died" }, PATH)
	RunLog.append({ "outcome": "extracted" }, PATH)
	var lines: PackedStringArray = FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(3)
	assert_str(lines[2]).contains("extracted")


func test_run_log_commas_in_values_cannot_break_columns() -> void:
	RunLog.append({ "cause": "a,b" }, PATH)
	var lines: PackedStringArray = FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	assert_int(lines[1].split(",").size()).is_equal(RunLog.COLUMNS.size())


func test_run_log_has_ammo_columns() -> void:
	for column: String in ["ammo_spent", "ammo_found", "ammo_left"]:
		assert_bool(RunLog.COLUMNS.has(column)).override_failure_message(column).is_true()


func test_run_log_old_header_is_set_aside_and_a_new_file_started() -> void:
	var old := FileAccess.open(PATH, FileAccess.WRITE)
	old.store_line("finished_at,outcome")
	old.store_line("x,died")
	old.close()
	RunLog.append({ "outcome": "extracted" }, PATH)
	var lines: PackedStringArray = FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
	assert_str(lines[0]).is_equal(",".join(RunLog.COLUMNS))
	assert_int(lines.size()).is_equal(2)
	var dir: String = PATH.get_base_dir()
	var aside: int = 0
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.begins_with("test_run_log_old_"):
			aside += 1
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(file_name)))
	assert_int(aside).is_equal(1)


func test_run_log_row_carries_ammo_from_the_armament() -> void:
	var armament := Armament.new(TestDefs.weapon(), TestDefs.weapon({ "id": "side" }), 100)
	armament.try_fire()
	armament.add_ammo(60)
	var pods: Array[Vector2] = [Vector2(100, 100)]
	var run := RaidRun.new(GameData.raid(), pods, 1)
	var row: Dictionary = run.log_row(0, armament)
	assert_int(row["ammo_spent"]).is_equal(armament.ammo_spent)
	assert_int(row["ammo_found"]).is_equal(60)
	assert_int(row["ammo_left"]).is_equal(armament.ammo)


func test_run_log_row_carries_bits_spent() -> void:
	var pods: Array[Vector2] = [Vector2(100, 100)]
	var row: Dictionary = RaidRun.new(GameData.raid(), pods, 1).log_row(0, null, 60)
	assert_bool(RunLog.COLUMNS.has("bits_spent")).is_true()
	assert_int(row["bits_spent"]).is_equal(60)


func test_run_log_has_loot_lost_after_loot_value() -> void:
	var at: int = RunLog.COLUMNS.find("loot_value")
	assert_int(at).is_greater_equal(0)
	assert_str(RunLog.COLUMNS[at + 1]).is_equal("loot_lost")


func test_run_log_row_carries_loot_lost() -> void:
	var pods: Array[Vector2] = [Vector2(100, 100)]
	var row: Dictionary = RaidRun.new(GameData.raid(), pods, 1).log_row(0, null, 0, 85)
	assert_int(row["loot_value"]).is_equal(0)
	assert_int(row["loot_lost"]).is_equal(85)


func test_run_log_row_loot_lost_defaults_to_zero() -> void:
	var pods: Array[Vector2] = [Vector2(100, 100)]
	assert_int(RaidRun.new(GameData.raid(), pods, 1).log_row(40)["loot_lost"]).is_equal(0)


func test_run_log_has_pod_screen_columns() -> void:
	for column: String in ["kept_slots", "recycled_bits"]:
		assert_bool(RunLog.COLUMNS.has(column)).override_failure_message(column).is_true()
