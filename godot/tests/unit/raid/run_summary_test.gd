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
	assert_str(lines[0]).is_equal("Bits  12")
	assert_str(lines[1]).is_equal("Items  2, worth 40")
	assert_str(lines[2]).is_equal("x x2")


func test_summary_death_shows_the_haul_lost() -> void:
	var haul := RaidHaul.new()
	haul.add_bits(30)
	haul.add_item("x", 3)
	assert_array(Array(RunSummary.haul_lines(false, haul, null, 55))).is_equal(
		["LOST  30 bits, 3 items (worth 55)"]
	)


func test_summary_long_haul_is_summed_up() -> void:
	var haul := RaidHaul.new()
	for k: int in 6:
		haul.add_item("i%d" % k, 1)
	var lines: PackedStringArray = RunSummary.haul_lines(true, haul, null, 6)
	assert_int(lines.size()).is_equal(5)
	assert_str(lines[4]).is_equal("+2 more")


func test_summary_items_two_to_a_line() -> void:
	var haul := RaidHaul.new()
	for k: int in 3:
		haul.add_item("i%d" % k, 1)
	var lines: PackedStringArray = RunSummary.haul_lines(true, haul, null, 3)
	assert_array(Array(lines.slice(2))).is_equal(["i0 x1   i1 x1", "i2 x1"])


func test_summary_extracted_with_no_items_says_none() -> void:
	var haul := RaidHaul.new()
	haul.add_bits(5)
	assert_array(Array(RunSummary.haul_lines(true, haul, null, 0))).is_equal(
		["Bits  5", "Items  none"]
	)


func test_summary_death_with_nothing_carried_says_so() -> void:
	assert_array(Array(RunSummary.haul_lines(false, RaidHaul.new(), null, 0))).is_equal(
		["Nothing carried"]
	)


func test_summary_death_lost_line_is_red() -> void:
	var run: RaidRun = _run()
	run.died("swarm")
	var haul := RaidHaul.new()
	haul.add_bits(9)
	var text: String = RunSummary.text(run, haul, null, 0)
	var red: String = RunSummary.LOST_COLOR.to_html(false)
	assert_str(text).contains("[color=#%s]LOST  9 bits, 0 items (worth 0)[/color]" % red)


func test_summary_extracted_has_no_colour_markup() -> void:
	var run: RaidRun = _run()
	run.outcome = "extracted"
	var haul := RaidHaul.new()
	haul.add_bits(9)
	assert_str(RunSummary.text(run, haul, null, 0)).not_contains("[color")


func test_raid_haul_snapshot_survives_lose() -> void:
	var haul := RaidHaul.new()
	haul.add_bits(7)
	haul.add_item("x", 2)
	var kept: RaidHaul = haul.snapshot()
	haul.lose()
	assert_int(kept.bits).is_equal(7)
	assert_int(kept.items["x"]).is_equal(2)


func test_summary_ends_with_the_next_step() -> void:
	var run: RaidRun = _run()
	run.outcome = "extracted"
	assert_str(RunSummary.text(run, null, null, 0, "F  to the pod")).ends_with("F  to the pod")
	assert_str(RunSummary.text(run)).ends_with("F  raid again")


func test_summary_death_names_the_lost_gun() -> void:
	var run: RaidRun = _run()
	run.died("swarm")
	assert_str(RunSummary.text(run, null, null, 0, "F", "RIFLE")).contains("LOST  RIFLE (your gun)")


func test_summary_extraction_never_lists_the_gun_as_lost() -> void:
	var run: RaidRun = _run()
	run.outcome = "extracted"
	assert_str(RunSummary.text(run, null, null, 0, "F", "RIFLE")).not_contains("LOST")


func test_summary_abandoned_run_is_headed_abandoned() -> void:
	var run: RaidRun = _run()
	run.died("abandoned")
	assert_str(RunSummary.text(run)).starts_with("ABANDONED")


func test_summary_names_the_rank_and_threat() -> void:
	var run: RaidRun = _run()
	run.threat.add(87.0)
	run.outcome = "extracted"
	assert_str(RunSummary.text(run)).contains("Rank  S, threat 87%")
