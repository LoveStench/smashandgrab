extends GdUnitTestSuite


func _run() -> RaidRun:
	var empty: Array[Vector2] = []
	var run := RaidRun.new(RaidDef.new(), empty, 1)
	run.seconds = 125.4
	run.kills = 42
	return run


func test_summary_extracted_shows_title_and_stats() -> void:
	var run: RaidRun = _run()
	run.outcome = "extracted"
	var text: String = RunSummary.text(run)
	assert_str(text).starts_with("EXTRACTED")
	assert_str(text).contains("Time  2:05")
	assert_str(text).contains("Kills  42")


func test_summary_death_names_the_cause() -> void:
	var run: RaidRun = _run()
	run.died("oxygen")
	assert_str(RunSummary.text(run)).starts_with("SUFFOCATED")


func test_summary_unknown_cause_falls_back_to_dead() -> void:
	var run: RaidRun = _run()
	run.died("mystery")
	assert_str(RunSummary.text(run)).starts_with("DEAD")


func test_summary_extracted_lists_the_haul() -> void:
	var haul := RaidHaul.new()
	haul.add_bits(12)
	haul.add_item("x", 2)
	var lines: PackedStringArray = RunSummary.haul_lines(true, haul, null, 40)
	assert_str(lines[0]).is_equal("Haul  12 bits, worth 40")
	assert_str(lines[1]).is_equal("x x2")


func test_summary_death_shows_the_haul_lost() -> void:
	assert_array(Array(RunSummary.haul_lines(false, RaidHaul.new(), null, 55))).is_equal(
		["Haul LOST  (worth 55)"]
	)


func test_summary_long_haul_is_summed_up() -> void:
	var haul := RaidHaul.new()
	for k: int in 6:
		haul.add_item("i%d" % k, 1)
	var lines: PackedStringArray = RunSummary.haul_lines(true, haul, null, 6)
	assert_int(lines.size()).is_equal(4)
	assert_str(lines[3]).is_equal("+2 more")


func test_summary_items_two_to_a_line() -> void:
	var haul := RaidHaul.new()
	for k: int in 3:
		haul.add_item("i%d" % k, 1)
	var lines: PackedStringArray = RunSummary.haul_lines(true, haul, null, 3)
	assert_array(Array(lines.slice(1))).is_equal(["i0 x1   i1 x1", "i2 x1"])
