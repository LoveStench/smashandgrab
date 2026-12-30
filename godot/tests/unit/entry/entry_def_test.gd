extends GdUnitTestSuite
## EntryDef (Draft 50): the launch's timings, shake and debris from data.


func test_entry_def_total_is_the_sum_of_the_beats() -> void:
	var def := EntryDef.new()
	def.flash_seconds = 0.1
	def.flight_seconds = 1.0
	def.warning_seconds = 0.5
	def.rush_seconds = 0.25
	def.impact_seconds = 0.5
	assert_float(def.total_seconds()).is_equal_approx(2.35, 0.0001)


## Draft 90: snappier (it was 2.5 to 3.5).
func test_entry_def_defaults_take_about_two_seconds() -> void:
	assert_float(EntryDef.new().total_seconds()).is_between(1.8, 2.5)


func test_entry_def_data_file_matches_the_defaults() -> void:
	var loaded: EntryDef = GameData.entry()
	var defaults := EntryDef.new()
	assert_float(loaded.total_seconds()).is_equal_approx(defaults.total_seconds(), 0.0001)
	assert_float(loaded.impact_shake).is_equal(defaults.impact_shake)
	assert_int(loaded.sparks).is_equal(defaults.sparks)
	assert_int(loaded.shards).is_equal(defaults.shards)


func test_entry_def_freeze_is_shorter_than_the_impact() -> void:
	var def: EntryDef = GameData.entry()
	assert_float(def.freeze_seconds).is_less(def.impact_seconds)


func test_entry_def_impact_shakes_hardest() -> void:
	var def: EntryDef = GameData.entry()
	assert_float(def.impact_shake).is_greater(def.rush_shake)
	assert_float(def.rush_shake).is_greater(def.flight_shake)
