extends GdUnitTestSuite
## Level content (chunks, biomes, quests, generator numbers) and its set-wide
## lint, on the real data and on hand-made sets.

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()


func _all_doors() -> PackedStringArray:
	return PackedStringArray(["N0", "E0", "S0", "W0"])


func test_level_content_real_data_has_no_set_problems() -> void:
	var problems: PackedStringArray = _content.check()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_level_content_four_biomes_are_implemented() -> void:
	assert_array(Array(_content.implemented_biomes())).contains_exactly(
		["biodome", "flesh", "industrial", "science"]
	)


func test_level_content_all_seven_biomes_are_listed() -> void:
	assert_int(_content.biomes.size()).is_equal(7)


func test_level_content_flight_recorder_quest_is_active_in_industrial() -> void:
	var active: Array[QuestDef] = _content.active_quests()
	assert_int(active.size()).is_equal(2)
	assert_str(active[1].item).is_equal("flight_recorder")
	assert_str(active[1].biome).is_equal("industrial")


func test_level_content_filtration_chip_quest_is_active_in_the_biodome() -> void:
	var active: Array[QuestDef] = _content.active_quests()
	assert_str(active[0].item).is_equal("filtration_chip")
	assert_str(active[0].biome).is_equal("biodome")


func test_level_content_candidates_match_biome_and_room() -> void:
	for chunk: ChunkDef in _content.candidates(["hall"], "science", PackedStringArray()):
		assert_str(chunk.room).is_equal("hall")
		assert_bool(chunk.biomes.has("science")).is_true()


func test_level_content_candidates_need_every_door() -> void:
	for chunk: ChunkDef in _content.candidates(ChunkDef.PLAIN_ROOMS, "industrial", _all_doors()):
		for door: String in _all_doors():
			assert_bool(chunk.has_door(door.left(1), 0)).is_true()


func test_level_content_candidates_filter_by_size() -> void:
	var big: Array[ChunkDef] = _content.candidates(
		ChunkDef.PLAIN_ROOMS,
		"science",
		PackedStringArray(),
		Vector2i(2, 2),
	)
	assert_bool(big.is_empty()).is_false()
	for chunk: ChunkDef in big:
		assert_int(chunk.width_slots).is_equal(2)
		assert_int(chunk.height_slots).is_equal(2)


func test_level_content_candidates_with_nest_have_a_nest_spot() -> void:
	for chunk: ChunkDef in _content.candidates(
		ChunkDef.PLAIN_ROOMS,
		"flesh",
		PackedStringArray(),
		Vector2i.ONE,
		"",
		true,
	):
		assert_int(chunk.count_of("n")).is_greater(0)


func test_level_content_quest_chunks_only_for_their_quest() -> void:
	var found: Array[ChunkDef] = _content.candidates(
		["quest"],
		"industrial",
		PackedStringArray(),
		Vector2i.ONE,
		"recover_flight_recorder",
	)
	assert_bool(found.is_empty()).is_false()
	assert_bool(_content.candidates(["quest"], "industrial", PackedStringArray()).is_empty()).is_true()


func test_level_content_big_sizes_largest_first() -> void:
	var sizes: Array[Vector2i] = _content.big_sizes("science")
	assert_bool(sizes.has(Vector2i(2, 2))).is_true()
	assert_vector(sizes[0]).is_equal(Vector2i(2, 2))


func test_level_content_biome_without_chunks_is_reported() -> void:
	var content := LevelContent.new()
	content.gen = GenDef.new()
	content.biomes["bare"] = BiomeDef.from_dict({ "id": "bare", "status": "implemented" })
	var problems: String = "\n".join(content.check())
	assert_str(problems).contains("biome 'bare' has no a four-door hall or corridor")
	assert_str(problems).contains("biome 'bare' has no a pod corridor with a door N")


func test_level_content_no_implemented_biome_is_reported() -> void:
	var content := LevelContent.new()
	content.gen = GenDef.new()
	assert_str("\n".join(content.check())).contains("no biome is implemented")


func test_level_content_chunk_with_unknown_biome_is_reported() -> void:
	var content := LevelContent.new()
	content.gen = GenDef.new()
	content.chunks.append(ChunkDef.from_dict({ "id": "lost", "biomes": ["moon"], "room": "hall" }))
	assert_str("\n".join(content.check())).contains("chunks/lost: biome 'moon' has no biome file")


func test_level_content_active_quest_in_planned_biome_is_reported() -> void:
	var content := LevelContent.new()
	content.gen = GenDef.new()
	content.biomes["church"] = BiomeDef.from_dict({ "id": "church", "status": "planned" })
	content.quests["relic"] = QuestDef.from_dict(
		{ "id": "relic", "name": "Relic", "status": "active", "item": "x", "biome": "church" }
	)
	assert_str("\n".join(content.check())).contains(
		"quests/relic: biome 'church' is not implemented"
	)


func test_gen_def_scaled_at_zero_and_hundred() -> void:
	assert_int(GenDef.scaled(2, 6, 0.0)).is_equal(2)
	assert_int(GenDef.scaled(2, 6, 100.0)).is_equal(6)
	assert_int(GenDef.scaled(2, 6, 50.0)).is_equal(4)


func test_gen_def_scaled_clamps_out_of_range_threat() -> void:
	assert_int(GenDef.scaled(2, 6, -40.0)).is_equal(2)
	assert_int(GenDef.scaled(2, 6, 250.0)).is_equal(6)


func test_gen_def_pods_for_never_below_minimum() -> void:
	var gen := GenDef.new()
	assert_int(gen.pods_for(0)).is_equal(gen.min_pods)
	assert_int(gen.pods_for(45)).is_equal(5)


func test_gen_def_cross_check_min_above_max_is_reported() -> void:
	assert_str("\n".join(GenDef.cross_check({ "hulk_width_min": 9, "hulk_width_max": 5 }))).contains(
		"hulk_width_min is above hulk_width_max"
	)


func test_biome_def_bad_tint_is_reported() -> void:
	assert_str("\n".join(BiomeDef.cross_check({ "floor_tint": "nope", "wall_tint": "ffffff" }))).contains(
		"floor_tint 'nope' must be a hex colour"
	)


func test_biome_def_sleepers_read_as_weights() -> void:
	var biome := BiomeDef.from_dict({ "sleepers": { "swarmer": 3, "brute": 1 } })
	assert_array(Array(biome.sleepers)).is_equal(["swarmer", "brute"])
	assert_int(biome.sleeper_total()).is_equal(4)


func test_biome_def_roll_sleeper_follows_the_weights() -> void:
	var biome := BiomeDef.from_dict({ "sleepers": { "swarmer": 3, "brute": 1 } })
	assert_str(biome.roll_sleeper(0)).is_equal("swarmer")
	assert_str(biome.roll_sleeper(2)).is_equal("swarmer")
	assert_str(biome.roll_sleeper(3)).is_equal("brute")


func test_biome_def_roll_past_the_total_gives_the_filler() -> void:
	var biome := BiomeDef.from_dict({ "sleepers": { "brute": 1, "swarmer": 3 } })
	assert_str(biome.roll_sleeper(99)).is_equal("swarmer")


func test_biome_def_filler_is_the_heaviest_sleeper() -> void:
	var biome := BiomeDef.from_dict({ "sleepers": { "spitter": 2, "swarmer": 9, "brute": 1 } })
	assert_str(biome.filler()).is_equal("swarmer")


func test_biome_def_empty_mix_has_no_filler() -> void:
	assert_str(BiomeDef.from_dict({ "sleepers": { } }).filler()).is_equal("")


func test_biome_def_zero_or_fractional_weight_is_reported() -> void:
	var text: String = "\n".join(
		BiomeDef.cross_check(
			{
				"floor_tint": "ffffff",
				"wall_tint": "ffffff",
				"sleepers": { "brute": 0, "lasso": 1.5 },
			}
		)
	)
	assert_str(text).contains("sleeper 'brute' weight must be a whole number, 1 or more")
	assert_str(text).contains("sleeper 'lasso' weight must be a whole number, 1 or more")


func test_biome_def_empty_sleepers_is_reported() -> void:
	assert_str(
		"\n".join(
			BiomeDef.cross_check({ "floor_tint": "ffffff", "wall_tint": "ffffff", "sleepers": { } })
		)
	).contains("sleepers needs at least one enemy")


func test_gen_def_sleeper_cap_of_an_unlisted_id_is_none() -> void:
	var gen := GenDef.from_dict({ "sleeper_caps": { "howler": 2 } })
	assert_int(gen.sleeper_cap("howler")).is_equal(2)
	assert_int(gen.sleeper_cap("swarmer")).is_equal(-1)


func test_gen_def_negative_sleeper_cap_is_reported() -> void:
	assert_str("\n".join(GenDef.cross_check({ "sleeper_caps": { "brute": -1 } }))).contains(
		"sleeper_caps 'brute' must be a whole number, 0 or more"
	)


func test_content_every_implemented_biome_has_a_part_family_and_props() -> void:
	var content: LevelContent = GameData.level_content()
	for id: String in content.implemented_biomes():
		assert_str(content.biomes[id].family).override_failure_message(id).is_not_empty()
		assert_bool(content.biomes[id].prop_weights.is_empty()) \
				.override_failure_message(id) \
				.is_false()


func test_biome_cross_check_reports_an_unknown_prop() -> void:
	var problems: PackedStringArray = BiomeDef.cross_check(
		{ "floor_tint": "ffffff", "wall_tint": "ffffff", "prop_weights": { "piano": 1 } }
	)
	assert_str("\n".join(problems)).contains("prop_weights 'piano' is not a prop")
