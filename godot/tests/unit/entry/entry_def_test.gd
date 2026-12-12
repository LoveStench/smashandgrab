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
	assert_float(EntryDef.new().shmup_start()).is_equal_approx(0.7, 0.0001)


## Owner playtest (Draft 36): extremely snappy; it was 3 s.
func test_entry_def_insertion_is_under_a_second() -> void:
	assert_float(EntryDef.new().insertion_seconds()).is_equal_approx(0.95, 0.0001)


func test_entry_def_data_file_matches_the_defaults() -> void:
	var loaded: EntryDef = GameData.entry()
	assert_float(loaded.shmup_seconds).is_equal(30.0)
	assert_int(loaded.pulses).is_equal(3)
	assert_int(loaded.buff_slots).is_equal(3)
	assert_float(loaded.laser_speed_scale).is_equal(0.5)


## Owner playtest (Draft 36): 27% and 69% felt the same; the middle felt right.
func test_entry_def_density_at_the_median_is_the_playtested_feel() -> void:
	assert_float(EntryDef.new().density(45)).is_equal_approx(1.32, 0.0001)
	assert_float(EntryDef.new().fire_scale(45)).is_equal_approx(1.0, 0.0001)


func test_entry_def_density_ends_match_the_data() -> void:
	assert_float(EntryDef.new().density(0)).is_equal_approx(0.7, 0.0001)
	assert_float(EntryDef.new().density(100)).is_equal_approx(2.2, 0.0001)


func test_entry_def_density_out_of_range_threat_is_clamped() -> void:
	assert_float(EntryDef.new().density(-20)).is_equal_approx(0.7, 0.0001)
	assert_float(EntryDef.new().density(140)).is_equal_approx(2.2, 0.0001)


func test_entry_def_high_threat_fires_more_often_than_low() -> void:
	var def := EntryDef.new()
	assert_float(def.fire_scale(69)).is_greater(def.fire_scale(27) * 1.4)
