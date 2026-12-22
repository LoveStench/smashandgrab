extends GdUnitTestSuite


func _data(overrides: Dictionary = { }) -> Dictionary:
	var data := {
		"id": "t",
		"bits_chance": 1.0,
		"bits_min": 1.0,
		"bits_max": 3.0,
		"rolls": 2.0,
		"roll_chance": 0.5,
		"rarity_low": { "common": 3.0, "rare": 1.0 },
		"rarity_high": { "common": 1.0, "rare": 3.0 },
		"entries": [{ "item": "a", "weight": 2.0, "min": 1.0, "max": 2.0 }],
	}
	data.merge(overrides, true)
	return data


func test_loot_table_valid_data_has_no_problems() -> void:
	assert_array(Array(DataSchema.validate(_data(), LootTableDef.SCHEMA))).is_empty()
	assert_array(Array(LootTableDef.cross_check(_data()))).is_empty()


func test_loot_table_from_dict_reads_weights_by_tier() -> void:
	var def := LootTableDef.from_dict(_data())
	assert_float(def.rarity_low[Rarity.COMMON]).is_equal(3.0)
	assert_float(def.rarity_low[Rarity.UNCOMMON]).is_equal(0.0)
	assert_float(def.rarity_high[Rarity.RARE]).is_equal(3.0)


func test_loot_table_from_dict_reads_entries() -> void:
	var def := LootTableDef.from_dict(_data())
	assert_array(Array(def.entry_items)).is_equal(["a"])
	assert_int(def.entry_max[0]).is_equal(2)
	assert_int(def.guaranteed).is_equal(-1)


func test_loot_table_guaranteed_reads_tier() -> void:
	assert_int(LootTableDef.from_dict(_data({ "guaranteed": "uncommon" })).guaranteed).is_equal(
		Rarity.UNCOMMON
	)


func test_loot_table_zero_bits_chance_is_rejected() -> void:
	assert_array(Array(LootTableDef.cross_check(_data({ "bits_chance": 0.0 })))).contains(
		["every loot table must be able to drop bits (bits_chance and bits_max above 0)"]
	)


func test_loot_table_bits_max_below_min_is_rejected() -> void:
	assert_array(Array(LootTableDef.cross_check(_data({ "bits_min": 5.0 })))).contains(
		["bits_max must be at least bits_min"]
	)


func test_loot_table_all_zero_weights_rejected() -> void:
	assert_array(Array(LootTableDef.cross_check(_data({ "rarity_low": { "common": 0.0 } })))).contains(
		["rarity_low: weights must add up to more than 0"]
	)


func test_loot_table_entry_bad_range_rejected() -> void:
	var entries: Array = [{ "item": "a", "weight": 1.0, "min": 3.0, "max": 2.0 }]
	assert_array(Array(LootTableDef.cross_check(_data({ "entries": entries })))).contains(
		["entry 0: needs 1 <= min <= max"]
	)


func test_loot_table_entry_unknown_field_rejected() -> void:
	var entries: Array = [{ "item": "a", "weight": 1.0, "min": 1.0, "max": 1.0, "wieght": 2.0 }]
	assert_array(Array(LootTableDef.cross_check(_data({ "entries": entries })))).contains(
		["entry 0: unknown field 'wieght'"]
	)


func test_loot_table_burst_fields_default_to_a_plain_burst() -> void:
	var def := LootTableDef.from_dict(_data())
	assert_int(def.burst_waves).is_equal(1)
	assert_float(def.burst_speed_scale).is_equal(1.0)
	assert_str(String(def.burst_cue)).is_empty()


func test_loot_table_burst_fields_are_read() -> void:
	var def := LootTableDef.from_dict(
		_data({ "burst_waves": 3.0, "burst_speed_scale": 1.6, "burst_cue": "loot_jackpot" })
	)
	assert_int(def.burst_waves).is_equal(3)
	assert_float(def.burst_speed_scale).is_equal_approx(1.6, 0.0001)
	assert_str(String(def.burst_cue)).is_equal("loot_jackpot")


func test_loot_table_burst_waves_out_of_range_rejected() -> void:
	for waves: float in [0.0, 6.0, 1.5]:
		var problems := DataSchema.validate(_data({ "burst_waves": waves }), LootTableDef.SCHEMA)
		assert_str("\n".join(problems)).override_failure_message(str(waves)).contains("burst_waves")


func test_loot_table_burst_speed_scale_out_of_range_rejected() -> void:
	for scale: float in [0.5, 3.5]:
		var problems := DataSchema.validate(
			_data({ "burst_speed_scale": scale }),
			LootTableDef.SCHEMA,
		)
		assert_str("\n".join(problems)).override_failure_message(str(scale)).contains(
			"burst_speed_scale"
		)


func test_expand_groups_shares_the_weight_within_each_rarity() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var table: LootTableDef = catalog.table("crate")
	var by_tier: Dictionary[int, float] = { }
	for k: int in table.entry_items.size():
		var item: ItemDef = catalog.item(table.entry_items[k])
		if item.kind == "gear":
			by_tier[item.tier] = by_tier.get(item.tier, 0.0) + table.entry_weights[k]
	assert_int(by_tier.size()).is_equal(4)
	for tier: int in by_tier:
		assert_float(by_tier[tier]).is_equal_approx(3.0, 0.001)


func test_group_of_found_only_guns_are_in_none() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	assert_str(LootTableDef.group_of(catalog.item("revolver"), catalog.items)).is_empty()
	assert_str(LootTableDef.group_of(catalog.item("maw"), catalog.items)).is_equal("guns")
	assert_str(LootTableDef.group_of(catalog.item("boots_rare_blueprint"), catalog.items)).is_equal(
		"gear_blueprints"
	)


func test_cross_check_unknown_group_is_reported() -> void:
	var data := {
		"bits_chance": 1.0,
		"bits_max": 1.0,
		"rarity_low": { "common": 1.0 },
		"rarity_high": { "common": 1.0 },
		"entries": [{ "group": "hats", "weight": 1.0 }],
	}
	assert_str("\n".join(LootTableDef.cross_check(data))).contains("'group' must be one of")
