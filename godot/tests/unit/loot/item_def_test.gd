extends GdUnitTestSuite


func _data(overrides: Dictionary = { }) -> Dictionary:
	var data := {
		"id": "thing",
		"name": "Thing",
		"flavour": "A thing.",
		"kind": "component",
		"rarity": "rare",
		"family": "organic",
		"stack": 10.0,
		"recycle_bits": 5.0,
		"uses": ["craft", "recycle"],
		"icon": "thing",
	}
	data.merge(overrides, true)
	return data


func test_item_def_valid_component_passes_schema_and_cross_check() -> void:
	assert_array(Array(DataSchema.validate(_data(), ItemDef.SCHEMA))).is_empty()
	assert_array(Array(ItemDef.cross_check(_data()))).is_empty()


func test_item_def_from_dict_reads_tier_and_uses() -> void:
	var def := ItemDef.from_dict(_data())
	assert_int(def.tier).is_equal(Rarity.RARE)
	assert_array(Array(def.uses)).is_equal(["craft", "recycle"])
	assert_int(def.stack).is_equal(10)


func test_item_def_run_power_kinds_are_run_power() -> void:
	for kind: String in ItemDef.RUN_POWER_KINDS:
		assert_bool(ItemDef.from_dict(_data({ "kind": kind })).is_run_power()).is_true()
	assert_bool(ItemDef.from_dict(_data()).is_run_power()).is_false()


func test_item_def_story_item_is_never_recyclable() -> void:
	var def := ItemDef.from_dict(_data({ "kind": "quest_story", "uses": ["quest", "recycle"] }))
	assert_bool(def.recyclable()).is_false()


func test_item_def_take_home_with_consume_is_rejected() -> void:
	assert_array(Array(ItemDef.cross_check(_data({ "uses": ["consume"] })))).contains(
		["only run power can have the use 'consume'"]
	)


func test_item_def_weapon_missing_fields_reports_each() -> void:
	var problems: PackedStringArray = ItemDef.cross_check(_data({ "kind": "weapon" }))
	assert_array(Array(problems)).contains(
		["a weapon needs 'weapon'", "a weapon needs 'blueprint'", "a weapon needs 'recipe'"]
	)


func test_item_def_recipe_count_zero_is_rejected() -> void:
	var problems: PackedStringArray = ItemDef.cross_check(
		_data({ "kind": "weapon", "weapon": "w", "blueprint": "b", "recipe": { "x": 0.0 } })
	)
	assert_array(Array(problems)).contains(
		["recipe count for 'x' must be a whole number of at least 1"]
	)


func test_item_def_blueprint_without_unlocks_is_rejected() -> void:
	assert_array(Array(ItemDef.cross_check(_data({ "kind": "blueprint" })))).contains(
		["a blueprint needs 'unlocks' (the item it crafts)"]
	)


func test_item_weapon_with_a_blueprint_but_no_recipe_is_reported() -> void:
	var data := {
		"kind": "weapon",
		"flavour": "x",
		"uses": ["equip"],
		"weapon": "w",
		"blueprint": "b",
	}
	assert_str("\n".join(ItemDef.cross_check(data))).contains("or neither (found only)")


func test_item_found_only_weapon_is_fine() -> void:
	var data := { "kind": "weapon", "flavour": "x", "uses": ["equip"], "weapon": "w" }
	assert_array(Array(ItemDef.cross_check(data))).is_empty()
