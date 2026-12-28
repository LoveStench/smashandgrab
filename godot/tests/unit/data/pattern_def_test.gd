extends GdUnitTestSuite
## Bullet patterns (Draft 68): fair by rule, not by luck.


func _data() -> Dictionary:
	return GameData.load_checked("patterns.json", PatternDef.SCHEMA).duplicate(true)


func _problems(data: Dictionary) -> String:
	return "\n".join(PatternDef.cross_check(data, ["spitter", "bloater"]))


func test_pattern_def_shipped_file_is_clean() -> void:
	assert_str(_problems(_data())).is_empty()


func test_pattern_def_every_pattern_leaves_a_gap_you_fit() -> void:
	for pattern: ShotPattern in GameData.patterns().patterns:
		assert_float(pattern.gap()).is_greater_equal(ShotPattern.LEAST_GAP)
		assert_float(pattern.tell_seconds).is_greater_equal(ShotPattern.LEAST_TELL)


func test_pattern_def_closed_fan_is_reported() -> void:
	var data: Dictionary = _data()
	data["patterns"]["fan"]["spread_degrees"] = 3
	assert_str(_problems(data)).contains("leaves a gap of")


func test_pattern_def_short_tell_is_reported() -> void:
	var data: Dictionary = _data()
	data["patterns"]["fan"]["tell_seconds"] = 0.2
	assert_str(_problems(data)).contains("tell_seconds")


func test_pattern_def_unknown_creature_is_reported() -> void:
	var data: Dictionary = _data()
	data["patterns"]["fan"]["creature"] = "ghost"
	assert_str(_problems(data)).contains("has no enemy file")


func test_pattern_def_nothing_for_easy_is_reported() -> void:
	var data: Dictionary = _data()
	data["patterns"]["fan"]["least_danger"] = 50
	assert_str(_problems(data)).contains("easiest hulks")
