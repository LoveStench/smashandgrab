extends GdUnitTestSuite
## The raid's shouts: one at a time, each under a second, a burst before loot.


func _callouts() -> RaidCallouts:
	var made: RaidCallouts = auto_free(RaidCallouts.new())
	add_child(made)
	made.set_process(false)
	return made


func test_raid_callouts_quiet_until_told() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts._process(0.1)
	assert_str(callouts.words()).is_empty()


func test_raid_callouts_burst_shows_then_leaves() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts.shout("THE HORDE IS ANGRY", "ALL LOOT X2", 2)
	callouts._process(0.01)
	assert_str(callouts.words()).is_equal("THE HORDE IS ANGRY\nALL LOOT X2")
	callouts._process(UiStyle.CALLOUT)
	assert_str(callouts.words()).is_empty()


func test_raid_callouts_last_under_a_second() -> void:
	assert_float(UiStyle.CALLOUT).is_less(1.0)


func test_raid_callouts_loot_gives_way_to_a_burst() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts.show_loot("GYRO CORE", "Rare part", Color.WHITE, null)
	callouts._process(0.01)
	assert_str(callouts.words()).is_equal("GYRO CORE")
	callouts.shout("RANK S", "ALL LOOT X3")
	callouts._process(0.01)
	assert_str(callouts.words()).starts_with("RANK S")


func test_raid_callouts_second_ticket_waits_its_turn() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts.show_loot("ONE", "", Color.WHITE, null)
	callouts.show_loot("TWO", "", Color.WHITE, null)
	callouts._process(0.01)
	assert_str(callouts.words()).is_equal("ONE")
	callouts._process(UiStyle.CALLOUT)
	assert_str(callouts.words()).is_equal("TWO")


func test_raid_callouts_burst_area_only_while_it_shows() -> void:
	var callouts: RaidCallouts = _callouts()
	assert_bool(callouts.burst_area().has_area()).is_false()
	callouts.shout("RANK A", "")
	callouts._process(0.01)
	assert_vector(callouts.burst_area().position).is_equal(RaidCallouts.BURST.position)
	callouts._process(UiStyle.CALLOUT)
	assert_bool(callouts.burst_area().has_area()).is_false()


func test_raid_callouts_longest_message_fits_its_area() -> void:
	for mood: String in ThreatMeter.MOODS:
		var wide: float = HudParts.wide("THE HORDE IS " + mood, RaidCallouts.BIG_SIZE)
		var room: float = RaidCallouts.BURST.size.x - RaidCallouts.Message.EDGE * 2.0
		assert_float(wide).is_less_equal(room)


func test_raid_callouts_clear_drops_everything() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts.shout("RANK B", "")
	callouts.show_loot("ONE", "", Color.WHITE, null)
	callouts.clear()
	callouts._process(0.01)
	assert_str(callouts.words()).is_empty()


## Enemy fire always draws on top (DESIGN pillar: fire is always readable).
func test_raid_callouts_sit_under_enemy_fire() -> void:
	var state: SceneState = (load("res://scenes/raid/raid_level.tscn") as PackedScene).get_state()
	var names := PackedStringArray()
	for k: int in state.get_node_count():
		names.append(state.get_node_name(k))
	assert_int(names.find("Callouts")).is_greater(names.find("Loot"))
	assert_int(names.find("Callouts")).is_less(names.find("EnemyShots"))


func test_raid_callouts_alarm_comes_first_and_the_rest_wait() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts.shout("RANK S", "ALL LOOT X3")
	callouts.alarm("YOU ARE BEING HUNTED")
	callouts._process(UiStyle.CALLOUT)
	assert_str(callouts.words()).is_equal("YOU ARE BEING HUNTED")
	callouts._process(RaidCallouts.ALARM_SECONDS)
	callouts._process(0.01)
	assert_str(callouts.words()).starts_with("RANK S")


func test_raid_callouts_clear_takes_the_alarm_down() -> void:
	var callouts: RaidCallouts = _callouts()
	callouts.alarm("YOU ARE BEING HUNTED")
	callouts.clear()
	assert_str(callouts.words()).is_empty()
