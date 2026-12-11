extends GdUnitTestSuite

var _flow: GameFlow
var _seen: Array[GameFlow.State] = []


func before_test() -> void:
	_flow = GameFlow.new()
	_seen.clear()
	_flow.changed.connect(
		func(state: GameFlow.State) -> void:
			_seen.append(state),
	)


func _result(outcome: String) -> RaidResult:
	var result := RaidResult.new()
	result.outcome = outcome
	return result


func _in_raid() -> void:
	_flow.start(false)
	_flow.launch()


func test_flow_start_with_title_shows_the_title() -> void:
	_flow.start(true)
	assert_int(_flow.state).is_equal(GameFlow.State.TITLE)
	assert_array(_seen).is_equal([GameFlow.State.TITLE])


func test_flow_start_without_title_goes_home() -> void:
	_flow.start(false)
	assert_int(_flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_flow_title_enters_the_mothership() -> void:
	_flow.start(true)
	assert_bool(_flow.enter_mothership()).is_true()
	assert_int(_flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_flow_launch_from_home_starts_a_raid() -> void:
	_in_raid()
	assert_int(_flow.state).is_equal(GameFlow.State.RAID)


func test_flow_extraction_goes_to_the_pod_screen() -> void:
	_in_raid()
	var result: RaidResult = _result("extracted")
	assert_bool(_flow.raid_finished(result)).is_true()
	assert_int(_flow.state).is_equal(GameFlow.State.POD)
	assert_object(_flow.last_result).is_same(result)


func test_flow_death_goes_straight_home() -> void:
	_in_raid()
	_flow.raid_finished(_result("died"))
	assert_int(_flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_flow_pod_launch_goes_home() -> void:
	_in_raid()
	_flow.raid_finished(_result("extracted"))
	assert_bool(_flow.pod_launched()).is_true()
	assert_int(_flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_flow_full_loop_visits_each_screen_in_order() -> void:
	_flow.start(true)
	_flow.enter_mothership()
	_flow.launch()
	_flow.raid_finished(_result("extracted"))
	_flow.pod_launched()
	_flow.quit_to_title()
	assert_array(_seen).is_equal(
		[
			GameFlow.State.TITLE,
			GameFlow.State.MOTHERSHIP,
			GameFlow.State.RAID,
			GameFlow.State.POD,
			GameFlow.State.MOTHERSHIP,
			GameFlow.State.TITLE,
		]
	)


func test_flow_launch_refused_outside_the_mothership() -> void:
	_flow.start(true)
	assert_bool(_flow.launch()).is_false()
	assert_int(_flow.state).is_equal(GameFlow.State.TITLE)


func test_flow_raid_result_refused_outside_a_raid() -> void:
	_flow.start(false)
	assert_bool(_flow.raid_finished(_result("extracted"))).is_false()
	assert_int(_flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_flow.last_result).is_null()


func test_flow_null_result_refused() -> void:
	_in_raid()
	assert_bool(_flow.raid_finished(null)).is_false()
	assert_int(_flow.state).is_equal(GameFlow.State.RAID)


func test_flow_pod_launch_refused_after_a_death() -> void:
	_in_raid()
	_flow.raid_finished(_result("died"))
	assert_bool(_flow.pod_launched()).is_false()


func test_flow_refused_move_emits_nothing() -> void:
	_flow.start(false)
	_seen.clear()
	_flow.enter_mothership()
	_flow.pod_launched()
	assert_array(_seen).is_empty()


## Stage 6: LAUNCH goes through the entry, then the raid.
func test_flow_launch_through_entry_goes_to_the_entry() -> void:
	_flow.start(false)
	assert_bool(_flow.launch(true)).is_true()
	assert_int(_flow.state).is_equal(GameFlow.State.ENTRY)


func test_flow_entry_finished_starts_the_raid() -> void:
	_flow.start(false)
	_flow.launch(true)
	assert_bool(_flow.entry_finished()).is_true()
	assert_int(_flow.state).is_equal(GameFlow.State.RAID)
	assert_array(_seen).is_equal(
		[GameFlow.State.MOTHERSHIP, GameFlow.State.ENTRY, GameFlow.State.RAID],
	)


func test_flow_entry_finished_refused_outside_the_entry() -> void:
	_in_raid()
	assert_bool(_flow.entry_finished()).is_false()
	assert_int(_flow.state).is_equal(GameFlow.State.RAID)
