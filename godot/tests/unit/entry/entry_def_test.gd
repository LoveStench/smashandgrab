extends GdUnitTestSuite
## EntryDef (Stage 6, D6): the threat boost and the sequence's timings.


func test_entry_def_no_boost_at_zero_threat() -> void:
	assert_float(EntryDef.new().threat_boost(0)).is_equal(0.0)


func test_entry_def_boost_at_threat_70_is_the_data_value() -> void:
	assert_float(EntryDef.new().threat_boost(70)).is_equal_approx(0.5, 0.0001)


func test_entry_def_boost_is_linear_in_threat() -> void:
	assert_float(EntryDef.new().threat_boost(35)).is_equal_approx(0.25, 0.0001)


func test_entry_def_negative_threat_gives_no_boost() -> void:
	assert_float(EntryDef.new().threat_boost(-10)).is_equal(0.0)


func test_entry_def_shmup_starts_after_flash_and_flight() -> void:
	assert_float(EntryDef.new().shmup_start()).is_equal_approx(2.35, 0.0001)


func test_entry_def_insertion_is_about_three_seconds() -> void:
	assert_float(EntryDef.new().insertion_seconds()).is_equal_approx(3.0, 0.0001)


func test_entry_def_data_file_matches_the_defaults() -> void:
	var loaded: EntryDef = GameData.entry()
	assert_float(loaded.shmup_seconds).is_equal(30.0)
	assert_int(loaded.pulses).is_equal(3)
	assert_int(loaded.buff_slots).is_equal(3)
	assert_float(loaded.laser_speed_scale).is_equal(0.5)
