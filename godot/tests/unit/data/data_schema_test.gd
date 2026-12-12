extends GdUnitTestSuite

const SCHEMA := {
	"name": { "type": TYPE_STRING },
	"speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"count": { "type": TYPE_INT, "min": 1.0 },
	"note": { "type": TYPE_STRING, "optional": true },
}


func _valid() -> Dictionary:
	return { "name": "a", "speed": 5.0, "count": 3.0 }


func test_validate_valid_data_has_no_errors() -> void:
	assert_array(Array(DataSchema.validate(_valid(), SCHEMA))).is_empty()


func test_validate_missing_field_reports_field() -> void:
	var data := _valid()
	data.erase("speed")
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("missing field 'speed'")


func test_validate_missing_optional_field_is_fine() -> void:
	assert_array(Array(DataSchema.validate(_valid(), SCHEMA))).is_empty()


func test_validate_unknown_field_reports_typo() -> void:
	var data := _valid()
	data["sped"] = 1.0
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("unknown field 'sped'")


func test_validate_wrong_type_reports_number_expected() -> void:
	var data := _valid()
	data["speed"] = "fast"
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("must be a number")


func test_validate_empty_string_is_rejected() -> void:
	var data := _valid()
	data["name"] = ""
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("non-empty string")


func test_validate_below_min_reports_limit() -> void:
	var data := _valid()
	data["speed"] = -1.0
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("at least 0")


func test_validate_above_max_reports_limit() -> void:
	var data := _valid()
	data["speed"] = 11.0
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("at most 10")


func test_validate_fractional_int_is_rejected() -> void:
	var data := _valid()
	data["count"] = 2.5
	assert_str(DataSchema.validate(data, SCHEMA)[0]).contains("whole number")


func test_apply_converts_json_floats_for_int_properties() -> void:
	var def: WeaponDef = WeaponDef.from_dict({ "ammo_per_shot": 2.0 })
	assert_int(typeof(def.ammo_per_shot)).is_equal(TYPE_INT)
	assert_int(def.ammo_per_shot).is_equal(2)


const ENUM_SCHEMA := { "mode": { "type": TYPE_STRING, "values": ["a", "b"] } }


func test_validate_string_in_allowed_values_is_fine() -> void:
	assert_array(Array(DataSchema.validate({ "mode": "b" }, ENUM_SCHEMA))).is_empty()


func test_validate_string_outside_allowed_values_lists_them() -> void:
	assert_str(DataSchema.validate({ "mode": "c" }, ENUM_SCHEMA)[0]).contains(
		"must be one of a, b (got 'c')"
	)


func test_enemy_cross_check_chase_needs_no_ranged_fields() -> void:
	assert_array(Array(EnemyDef.cross_check({ "behaviour": "chase" }))).is_empty()


func test_enemy_cross_check_ranged_missing_fields_reports_each() -> void:
	assert_int(EnemyDef.cross_check({ "behaviour": "hold_at_range" }).size()).is_equal(4)


const ARRAY_SCHEMA := { "tags": { "type": TYPE_ARRAY, "values": ["x", "y"], "min_items": 1 } }


func test_validate_array_of_allowed_items_is_fine() -> void:
	assert_array(Array(DataSchema.validate({ "tags": ["x", "y"] }, ARRAY_SCHEMA))).is_empty()


func test_validate_array_not_an_array_is_rejected() -> void:
	assert_str(DataSchema.validate({ "tags": "x" }, ARRAY_SCHEMA)[0]).contains("must be an array")


func test_validate_array_too_few_items_is_rejected() -> void:
	assert_str(DataSchema.validate({ "tags": [] }, ARRAY_SCHEMA)[0]).contains(
		"needs at least 1 item"
	)


func test_validate_array_item_outside_values_lists_them() -> void:
	assert_str(DataSchema.validate({ "tags": ["z"] }, ARRAY_SCHEMA)[0]).contains(
		"items must be among x, y (got 'z')"
	)


func test_validate_bool_field_accepts_only_true_or_false() -> void:
	var schema := { "fixed": { "type": TYPE_BOOL } }
	assert_array(Array(DataSchema.validate({ "fixed": true }, schema))).is_empty()
	assert_str(DataSchema.validate({ "fixed": 1.0 }, schema)[0]).contains("must be true or false")
