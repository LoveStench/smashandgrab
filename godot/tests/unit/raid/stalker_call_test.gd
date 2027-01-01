extends GdUnitTestSuite
## Whether the Scorpion is on a hulk and when it first comes: rare, never for someone
## new, never by chance on a hulk a ritual called, always where the Sixth Deepening says.

const RUNS := 4000

var _def: ScorpionDef


func before_test() -> void:
	_def = GameData.scorpion()


func _odds(difficulty: String, called_by: String = "", extracted: int = 50) -> float:
	var content: LevelContent = GameData.level_content()
	var hulk: DifficultyDef = DifficultyDef.find(content.difficulties, difficulty)
	return StalkerCall.odds_on(_def, hulk, called_by, extracted)


func test_stalker_odds_rise_with_difficulty_to_fifteen_percent() -> void:
	var odds: Array[float] = []
	for id: String in ["easy", "medium", "hard", "extreme", "good_luck"]:
		odds.append(snappedf(_odds(id), 0.001))
	assert_array(odds).is_equal([0.0, 0.04, 0.08, 0.12, 0.15] as Array[float])


func test_stalker_never_before_enough_escapes() -> void:
	assert_float(_odds("good_luck", "", _def.after_escapes - 1)).is_equal(0.0)
	assert_float(_odds("good_luck", "", _def.after_escapes)).is_greater(0.0)


func test_stalker_never_by_chance_on_a_hulk_a_ritual_called() -> void:
	assert_float(_odds("good_luck", HulkSummon.MAJOR)).is_equal(0.0)
	assert_float(_odds("good_luck", HulkSummon.MINOR)).is_equal(0.0)


func test_stalker_after_the_sixth_deepening_is_sure_only_on_what_it_called() -> void:
	var worst: DifficultyDef = DifficultyDef.find(
		GameData.level_content().difficulties,
		"good_luck",
	)
	var deep: DifficultyDef = RitualRules.deepened(GameData.rituals(), worst, 10)
	assert_float(StalkerCall.odds_on(_def, deep, HulkSummon.MAJOR, 0)).is_equal(1.0)
	assert_float(StalkerCall.odds_on(_def, deep, HulkSummon.MINOR, 50)).is_equal(0.0)
	assert_float(StalkerCall.odds_on(_def, deep, "", 50)).is_equal_approx(0.15, 0.001)


func test_stalker_comes_about_as_often_as_its_odds() -> void:
	var came: int = 0
	for k: int in RUNS:
		came += 1 if StalkerCall.new(_def, 0.15, k).coming else 0
	assert_float(float(came) / RUNS).is_equal_approx(0.15, 0.02)


func test_stalker_no_odds_never_and_full_odds_always() -> void:
	for k: int in 200:
		assert_bool(StalkerCall.new(_def, 0.0, k).coming).is_false()
		assert_bool(StalkerCall.new(_def, 1.0, k).coming).is_true()


func test_stalker_same_seed_same_answer() -> void:
	var one := StalkerCall.new(_def, 0.5, 77)
	var two := StalkerCall.new(_def, 0.5, 77)
	assert_bool(one.coming).is_equal(two.coming)
	assert_float(one.at).is_equal(two.at)
	assert_float(one.at).is_between(_def.comes_from, _def.comes_by)


func test_stalker_is_due_once_and_not_after_a_pod_is_set_off() -> void:
	var call := StalkerCall.new(_def, 1.0, 5)
	assert_bool(call.is_due(call.at - 0.1, false)).is_false()
	assert_bool(call.is_due(call.at, true)).is_false()
	assert_bool(call.is_due(call.at, false)).is_true()
	call.came = true
	assert_bool(call.is_due(call.at, false)).is_false()
