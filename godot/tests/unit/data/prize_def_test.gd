extends GdUnitTestSuite
## data/prizes.json (Draft 68): the shipped file, and what the lint catches.


func _data() -> Dictionary:
	return GameData.load_checked("prizes.json", PrizeRules.SCHEMA).duplicate(true)


func _problems(data: Dictionary) -> String:
	return "\n".join(
		PrizeDef.check_all(
			data,
			["nest"],
			["industrial", "science", "flesh", "biodome"],
			["swarmer", "spitter", "lasso", "brute", "nest"],
		)
	)


func test_prizes_shipped_file_is_clean() -> void:
	assert_str(_problems(_data())).is_empty()


func test_prizes_every_known_prize_is_there() -> void:
	assert_array(_data()["prizes"].keys()).contains_exactly_in_any_order(PrizeDef.KNOWN)


func test_prizes_every_implemented_biome_has_one() -> void:
	var content: LevelContent = GameData.level_content()
	for biome: String in content.implemented_biomes():
		var hulk: HulkDef = HulkDef.make(
			"One",
			PackedStringArray([biome]),
			Vector2i(5, 5),
			DifficultyDef.new(),
			7,
		)
		assert_str(content.prizes.id_for(hulk)).is_not_empty()


func test_prizes_unknown_id_is_reported() -> void:
	var data: Dictionary = _data()
	data["prizes"]["ghost"] = data["prizes"]["the_heart"]
	assert_str(_problems(data)).contains("nothing that makes it work")


func test_prizes_missing_table_biome_and_creature_are_reported() -> void:
	var data: Dictionary = _data()
	data["prizes"]["the_heart"]["table"] = "none"
	data["prizes"]["the_heart"]["biome"] = "swamp"
	data["prizes"]["the_heart"]["creatures"] = ["ghost"]
	assert_str(_problems(data)).contains("no loot file")
	assert_str(_problems(data)).contains("no biome file")
	assert_str(_problems(data)).contains("creature 'ghost'")


func test_prizes_vault_with_too_few_creatures_is_reported() -> void:
	var data: Dictionary = _data()
	data["prizes"]["specimen_vault"]["creatures"] = ["swarmer"]
	assert_str(_problems(data)).contains("a creature for each cell")


func test_prizes_hulk_with_no_fitting_biome_has_none() -> void:
	var hulk: HulkDef = HulkDef.make(
		"None",
		PackedStringArray(["church"]),
		Vector2i(5, 5),
		DifficultyDef.new(),
		7,
	)
	assert_str(GameData.level_content().prizes.id_for(hulk)).is_empty()
