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
