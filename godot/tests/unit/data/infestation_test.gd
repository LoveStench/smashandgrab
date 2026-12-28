extends GdUnitTestSuite
## Infested hulks (Draft 68): data/infestations.json, how a hulk gets one, and
## what it does to the difficulty and the level.

var _rules: InfestationRules
var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()
	_rules = _content.infestations


func _data() -> Dictionary:
	return GameData.load_checked("infestations.json", InfestationRules.SCHEMA).duplicate(true)


func _problems(data: Dictionary) -> String:
	return "\n".join(InfestationRules.check_all(data, LevelLayout.ENEMY_CHARS.values()))


func _hulk(seed_value: int, difficulty: String = "hard") -> HulkDef:
	return HulkDef.make(
		"Test",
		PackedStringArray(["industrial", "flesh"]),
		Vector2i(6, 5),
		DifficultyDef.find(_content.difficulties, difficulty),
		seed_value,
	)


func _share(mix: Dictionary, creature: String) -> float:
	var total: float = 0.0
	for id: String in mix:
		total += float(mix[id])
	return float(mix.get(creature, 0.0)) / total


func test_infestations_shipped_file_is_clean() -> void:
	assert_str(_problems(_data())).is_empty()


func test_infestations_creature_with_no_file_is_reported() -> void:
	var data: Dictionary = _data()
	data["kinds"]["spitters"]["creature"] = "ghost"
	assert_str(_problems(data)).contains("no enemy file")
	assert_str(_problems(data)).contains("cannot sleep")


func test_infestations_applied_gives_the_creature_its_share() -> void:
	var base: DifficultyDef = DifficultyDef.find(_content.difficulties, "medium")
	for kind: InfestationDef in _rules.kinds.values():
		var made: DifficultyDef = kind.applied(base)
		assert_float(_share(made.arrivals, kind.creature)).is_equal_approx(kind.share, 0.001)
		assert_float(_share(made.tough_arrivals, kind.creature)).is_equal_approx(kind.share, 0.001)
		assert_bool(made.may_sleep(kind.creature)).is_true()
		assert_float(made.loot_amount).is_greater(base.loot_amount)


func test_infestations_applied_leaves_the_data_s_own_difficulty_alone() -> void:
	var base: DifficultyDef = DifficultyDef.find(_content.difficulties, "easy")
	var arrivals: Dictionary = base.arrivals.duplicate()
	var sleeps: Array = base.sleeper_kinds.duplicate()
	_rules.kinds["bloaters"].applied(base)
	assert_dict(base.arrivals).is_equal(arrivals)
	assert_array(base.sleeper_kinds).is_equal(sleeps)


func test_infestations_same_hulk_settles_the_same_way() -> void:
	for seed_value: int in range(1, 60):
		var first: HulkDef = _hulk(seed_value)
		var second: HulkDef = _hulk(seed_value)
		_rules.settle(first)
		_rules.settle(second)
		assert_str(first.infestation).is_equal(second.infestation)


func test_infestations_come_about_as_often_as_the_data_says() -> void:
	var hits: int = 0
	for seed_value: int in range(1, 1001):
		var hulk: HulkDef = _hulk(seed_value)
		_rules.settle(hulk)
		hits += 0 if hulk.infestation.is_empty() else 1
	assert_float(hits / 1000.0).is_equal_approx(_rules.chance, 0.08)


func test_infestations_keep_off_hulks_that_are_too_easy() -> void:
	for seed_value: int in range(1, 200):
		var hulk: HulkDef = _hulk(seed_value, "easy")
		_rules.settle(hulk)
		if not hulk.infestation.is_empty():
			assert_int(_rules.kinds[hulk.infestation].from_danger).is_less_equal(hulk.danger)


func test_infestations_never_on_the_event_hulk() -> void:
	for seed_value: int in range(1, 60):
		var hulk: HulkDef = _hulk(seed_value)
		hulk.is_event = true
		_rules.settle(hulk)
		assert_str(hulk.infestation).is_empty()


func test_infestations_launch_keeps_it_and_its_difficulty() -> void:
	var hulk: HulkDef = _hulk(5)
	hulk.infestation = "spitters"
	hulk.difficulty = _rules.kinds["spitters"].applied(hulk.difficulty)
	var launched: HulkDef = hulk.for_launch(3)
	assert_str(launched.infestation).is_equal("spitters")
	assert_object(launched.difficulty).is_same(hulk.difficulty)


func test_infestations_level_holds_more_of_the_creature() -> void:
	var mark: String = SpotFiller.enemy_mark("bloater")
	var plain: int = 0
	var full: int = 0
	for seed_value: int in range(1, 9):
		var hulk: HulkDef = _hulk(seed_value)
		plain += "".join(LevelGenerator.generate(_content, hulk).rows()).count(mark)
		hulk.infestation = "bloaters"
		hulk.difficulty = _rules.kinds["bloaters"].applied(hulk.difficulty)
		var level: GeneratedLevel = LevelGenerator.generate(_content, hulk)
		assert_array(level.problems).is_empty()
		full += "".join(level.rows()).count(mark)
	assert_int(full).is_greater(plain * 3)
