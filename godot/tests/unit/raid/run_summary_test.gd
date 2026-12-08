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
