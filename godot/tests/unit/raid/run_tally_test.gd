extends GdUnitTestSuite
## What the run log says a raid did to you and what you used.


func test_tally_damage_adds_up_by_cause_the_most_first() -> void:
	var tally := RunTally.new()
	tally.took(10.0, "spitter")
	tally.took(20.0, "swarm")
	tally.took(5.0, "swarm")
	assert_str(tally.row(Consumables.new())["damage_taken"]).is_equal("swarm:25 spitter:10")


func test_tally_damage_of_nothing_is_not_listed() -> void:
	var tally := RunTally.new()
	tally.took(0.0, "swarm")
	assert_str(tally.row(Consumables.new())["damage_taken"]).is_empty()


func test_tally_counts_the_seconds_each_gun_is_in_hand() -> void:
	var tally := RunTally.new()
	tally.tick(3.0, "smg", 0)
	tally.tick(8.0, "shotgun", 0)
	tally.tick(2.0, "smg", 0)
	assert_str(tally.row(Consumables.new())["gun_seconds"]).is_equal("shotgun:8 smg:5")


func test_tally_keeps_the_first_time_at_s() -> void:
	var tally := RunTally.new()
	tally.tick(40.0, "smg", 2)
	tally.tick(10.0, "smg", RunTally.RANK_S)
	tally.tick(10.0, "smg", 2)
	tally.tick(10.0, "smg", RunTally.RANK_S)
	assert_str(tally.row(Consumables.new())["s_at"]).is_equal("50")


func test_tally_never_at_s_is_blank() -> void:
	var tally := RunTally.new()
	tally.tick(40.0, "smg", 2)
	assert_str(tally.row(Consumables.new())["s_at"]).is_empty()


func test_tally_counts_only_supplies_that_were_used() -> void:
	var supplies := Consumables.new()
	supplies.add_stims(1)
	supplies.add_grenades(2)
	supplies.use_stim()
	supplies.use_stim()
	supplies.use_grenade()
	var row: Dictionary = RunTally.new().row(supplies)
	assert_array([row["stims_used"], row["grenades_used"]]).is_equal([1, 1])


func test_tally_every_column_is_in_the_run_log() -> void:
	for column: String in RunTally.new().row(Consumables.new()):
		assert_bool(RunLog.COLUMNS.has(column)).override_failure_message(column).is_true()
