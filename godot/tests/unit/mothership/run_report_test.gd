extends GdUnitTestSuite
## The receipt's words on HOME AGAIN (Draft 67).


func _report(extracted: bool) -> RunReport:
	var made := RunReport.new()
	made.extracted = extracted
	made.bits = 1200
	made.kills = 40
	return made


func _names(report: RunReport) -> Array:
	return report.rows().map(
		func(row: PackedStringArray) -> String:
			return row[0],
	)


func test_report_total_adds_what_came_home() -> void:
	var report: RunReport = _report(true)
	report.recycled = 100
	report.refund = 50
	assert_str(report.total_text()).is_equal("+1,350")
	assert_array(_names(report)).contains(["Recycled", "Supplies refunded"])


func test_report_leaves_out_empty_lines() -> void:
	assert_array(_names(_report(true))).not_contains(["Recycled", "Supplies refunded"])


func test_report_death_loses_the_bits_and_names_the_cause() -> void:
	var report: RunReport = _report(false)
	report.cause = "oxygen"
	assert_str(report.total_text()).is_equal("-1,200")
	assert_str(report.head()).is_equal("SUFFOCATED")
	assert_str(report.sign_text()).is_equal("WRITTEN OFF")


func test_report_unknown_cause_still_has_a_head() -> void:
	var report: RunReport = _report(false)
	report.cause = "a new way to die"
	assert_str(report.head()).is_equal("WRITTEN OFF")


func test_report_long_loss_is_cut_short() -> void:
	var report: RunReport = _report(false)
	assert_str(report.foot()).contains("The kit was free")
	for k: int in RunReport.MOST_LOST + 2:
		report.lost.append("Thing")
	assert_str(report.foot()).contains("and 2 more")


func test_report_quest_lines_show_only_on_a_good_run() -> void:
	var report: RunReport = _report(true)
	report.quests = [PackedStringArray(["Close work", "+88"])]
	assert_array(_names(report)).contains(["Close work"])
	report.extracted = false
	assert_array(_names(report)).not_contains(["Close work"])
