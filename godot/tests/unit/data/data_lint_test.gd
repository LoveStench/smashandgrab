extends GdUnitTestSuite

const FIXTURES := "res://tests/helpers/lint_fixtures"


func _fixture_errors() -> String:
	return "\n".join(DataLint.lint(FIXTURES))


func test_lint_real_data_is_clean() -> void:
	var errors: PackedStringArray = DataLint.lint("res://data")
	assert_array(Array(errors)).override_failure_message("\n".join(errors)).is_empty()


func test_lint_broken_json_reports_line() -> void:
	assert_str(_fixture_errors()).contains("broken.json: line")


func test_lint_id_not_matching_file_name_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"wrong_id.json: id 'something_else' must match the file name"
	)


func test_lint_missing_field_names_file_and_field() -> void:
	assert_str(_fixture_errors()).contains("missing_damage.json: missing field 'damage'")


func test_lint_player_bad_reference_is_reported() -> void:
	assert_str(_fixture_errors()).contains("primary_weapon 'laser_cannon' has no file")


func test_lint_cue_with_missing_stream_is_reported() -> void:
	assert_str(_fixture_errors()).contains("cue 'ghost' stream res://nope.wav does not exist")


func test_lint_file_in_unknown_folder_is_reported() -> void:
	assert_str(_fixture_errors()).contains("mystery/thing.json: no schema for this location")


func test_lint_feel_out_of_range_value_is_reported() -> void:
	assert_str(_fixture_errors()).contains("feel.json: field 'shake_fire' must be at most 1")


func test_lint_ranged_enemy_without_range_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"spitter_no_range.json: behaviour 'hold_at_range' needs 'attack_range' above 0"
	)


func test_lint_enemy_unknown_field_value_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"bad_field.json: field 'field' must be one of ground, air"
	)


func test_lint_nest_spawning_unknown_enemy_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"nest_bad_spawn.json: nest_spawn 'gremlin' has no enemy file"
	)


func test_lint_nest_alt_spawn_unknown_enemy_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"nest_bad_alt.json: nest_spawn_alt 'goblin' has no enemy file"
	)


func test_lint_item_with_no_use_is_reported() -> void:
	assert_str(_fixture_errors()).contains("no_use.json: field 'uses' needs at least 1 item")


func test_lint_component_in_no_loot_table_is_reported() -> void:
	assert_str(_fixture_errors()).contains("items/lonely_part.json: component is in no loot table")


func test_lint_component_in_a_loot_table_is_fine() -> void:
	assert_str(_fixture_errors()).not_contains("items/listed_part.json")


func test_lint_weapon_recipe_too_small_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"items/bad_gun.json: recipe has 1 components (allowed 2-4)"
	)


func test_lint_weapon_without_blueprint_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"items/bad_gun.json: blueprint 'nope_blueprint' is missing"
	)


func test_lint_weapon_without_weapon_file_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"items/bad_gun.json: weapon 'ray_gun' has no weapons file"
	)


func test_lint_story_item_recyclable_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"story_recycle.json: a story quest item cannot be recycled"
	)


func test_lint_run_power_without_power_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"stim_no_power.json: run power 'stim' needs 'power' above 0"
	)


func test_lint_component_without_family_is_reported() -> void:
	assert_str(_fixture_errors()).contains("part_no_family.json: a component needs a 'family'")


func test_lint_loot_table_without_bits_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"no_bits.json: every loot table must be able to drop bits"
	)


func test_lint_loot_table_unknown_rarity_is_reported() -> void:
	assert_str(_fixture_errors()).contains("no_bits.json: rarity_high: unknown rarity 'shiny'")


func test_lint_loot_entry_unknown_item_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"loot/no_bits.json: entry item 'ghost_item' has no item file"
	)


func test_lint_loot_table_burst_waves_out_of_range_is_reported() -> void:
	assert_str(_fixture_errors()).contains("no_bits.json: field 'burst_waves' must be at most 5")


func test_lint_loot_table_unknown_burst_cue_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"loot/no_bits.json: burst_cue 'no_such_cue' is not a cue in cues.json"
	)


func test_lint_kit_out_of_range_value_is_reported() -> void:
	assert_str(_fixture_errors()).contains("kit.json: field 'grenade_range' must be at least 32")


func test_lint_kit_fuse_shorter_than_flight_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"kit.json: grenade_fuse_seconds must be at least grenade_flight_seconds"
	)


func test_lint_vending_item_not_run_power_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"vending/bad_vend.json: item 'listed_part' must be run power"
	)


func test_lint_vending_zero_price_is_reported() -> void:
	assert_str(_fixture_errors()).contains("bad_vend.json: field 'price' must be at least")


func test_lint_vending_unknown_item_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"vending/ghost_vend.json: item 'ghost_item' has no item file"
	)


func test_lint_enemy_without_loot_table_is_reported() -> void:
	assert_str(_fixture_errors()).contains("bad_field.json: enemy needs a 'loot' table")


func test_lint_container_missing_loot_table_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"containers/bad_crate.json: loot 'nothing_here' has no loot table file"
	)


func test_lint_container_bad_footprint_is_reported() -> void:
	assert_str(_fixture_errors()).contains("bad_crate.json: field 'width' must be at most 2")


func test_lint_container_zero_hp_is_reported() -> void:
	assert_str(_fixture_errors()).contains("bad_crate.json: field 'hp' must be at least 1")


func test_lint_container_missing_sprite_is_reported() -> void:
	assert_str(_fixture_errors()).contains("bad_crate.json: sprite res://nope.png does not exist")


func test_lint_loot_rules_grain_cap_below_one_is_reported() -> void:
	assert_str(_fixture_errors()).contains("field 'grain_cap' must be at least 1")


func test_lint_loot_rules_grain_saturation_above_one_is_reported() -> void:
	assert_str(_fixture_errors()).contains("field 'grain_saturation' must be at most 1")


func test_lint_loot_rules_stale_bits_chips_max_is_reported() -> void:
	assert_str(_fixture_errors()).contains("unknown field 'bits_chips_max'")


func test_lint_chunk_open_edge_without_door_is_reported() -> void:
	assert_str(_fixture_errors()).contains("open_edge.json: edge cell (0, 7) must be wall")


func test_lint_biome_sleeper_without_enemy_file_is_reported() -> void:
	assert_str(_fixture_errors()).contains("odd_biome.json: sleeper 'nobody' has no enemy file")


func test_lint_quest_item_not_a_story_item_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"wrong_item.json: item 'lonely_part' must be a quest_story item"
	)


func test_lint_implemented_biome_without_chunks_is_reported() -> void:
	assert_str(_fixture_errors()).contains("biome 'odd_biome' has no a pod corridor with a door N")


func test_lint_mothership_freebie_gun_with_no_weapon_is_reported() -> void:
	var errors := PackedStringArray()
	DataLint._check_mothership(
		"res://data",
		"mothership.json",
		{ "freebie_weapon": "laser" },
		errors,
	)
	assert_str("\n".join(errors)).contains("freebie_weapon 'laser' has no file")


func test_lint_mothership_real_freebie_gun_passes() -> void:
	var errors := PackedStringArray()
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/mothership.json")
	)
	DataLint._check_mothership("res://data", "mothership.json", data, errors)
	assert_array(Array(errors)).is_empty()


func test_lint_quest_reward_item_without_file_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"bad_reward.json: reward item 'golden_toaster' has no item file"
	)


func test_lint_quest_reward_count_below_one_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"bad_reward.json: reward_items 'lonely_part' must be a whole number of at least 1"
	)


func test_lint_quest_giver_without_npc_file_is_reported() -> void:
	assert_str(_fixture_errors()).contains("bad_reward.json: giver 'nobody_here' has no npc file")


func test_lint_item_without_flavour_is_reported() -> void:
	assert_str(_fixture_errors()).contains("no_flavour.json: missing field 'flavour'")


func test_lint_item_flavour_too_long_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"long_flavour.json: flavour is 83 characters (at most 64)"
	)


func test_lint_item_with_short_flavour_is_fine() -> void:
	assert_str(_fixture_errors()).not_contains("listed_part.json: flavour")


## Stage 6: the entry's data.
func test_lint_entry_out_of_range_value_is_reported() -> void:
	assert_str(_fixture_errors()).contains("entry.json: field 'pulses' must be at most 9")


func test_lint_entry_wave_with_unknown_foe_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"entry_waves.json: wave 0: foe 'nobody' has no file in entry_foes"
	)


func test_lint_entry_foe_with_unknown_sprite_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"ghost_sprite.json: sprite 'phantom' has no file in enemies"
	)


func test_lint_entry_foe_spiral_without_spin_is_reported() -> void:
	assert_str(_fixture_errors()).contains(
		"spiral_no_spin.json: a spiral needs a non-zero spin_degrees"
	)


func test_lint_buff_short_too_long_is_reported() -> void:
	assert_str(_fixture_errors()).contains("long_short.json: short is longer than 8 characters")


func test_lint_difficulty_unknown_enemy_and_rarity_are_reported() -> void:
	assert_str(_fixture_errors()).contains("ghosts.json: enemy 'goblin' has no enemy file")
	assert_str(_fixture_errors()).contains("ghosts.json: field 'top_rarity' must be one of")


## Stage 7a: a cue may cut off another cue's sound; it must name a real cue.
func test_lint_cue_stopping_an_unknown_cue_is_reported() -> void:
	var errors := PackedStringArray()
	DataLint._lint_cues(
		"cues.json",
		{ "a": { "stream": "", "volume_db": 0, "max_voices": 1, "min_interval": 0, "stops": "b" } },
		errors,
	)
	assert_str("\n".join(errors)).contains("cue 'a' stops 'b', which is not a cue")


func test_lint_cue_stopping_a_real_cue_passes() -> void:
	var errors := PackedStringArray()
	var cue: Dictionary = {
		"stream": "res://assets/audio/raid/kit_deny.wav",
		"volume_db": 0,
		"max_voices": 1,
		"min_interval": 0,
	}
	var stopper: Dictionary = cue.duplicate()
	stopper["stops"] = "b"
	DataLint._lint_cues("cues.json", { "a": stopper, "b": cue }, errors)
	assert_array(Array(errors)).is_empty()
