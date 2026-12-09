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
