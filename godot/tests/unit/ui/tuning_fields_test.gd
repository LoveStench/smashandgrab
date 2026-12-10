extends GdUnitTestSuite

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"speed": { "type": TYPE_FLOAT, "min": 0.0 },
	"share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"count": { "type": TYPE_INT, "min": 0.0, "max": 64.0 },
}


func _out_path() -> String:
	return "user://tuning_fields_test.json"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_out_path()))


func test_tuning_numeric_fields_skip_strings_and_keep_order() -> void:
	assert_array(Array(TuningFields.numeric_fields(SCHEMA))).is_equal(["speed", "share", "count"])


func test_tuning_range_uses_schema_min_and_max() -> void:
	assert_vector(TuningFields.range_for(SCHEMA["share"], 0.5)).is_equal(Vector2(0.0, 1.0))


func test_tuning_range_without_max_is_three_times_value() -> void:
	assert_vector(TuningFields.range_for(SCHEMA["speed"], 100.0)).is_equal(Vector2(0.0, 300.0))


func test_tuning_range_without_max_zero_value_is_at_least_ten() -> void:
	assert_vector(TuningFields.range_for(SCHEMA["speed"], 0.0)).is_equal(Vector2(0.0, 10.0))


func test_tuning_step_int_is_one() -> void:
	assert_float(TuningFields.step_for(SCHEMA["count"], Vector2(0, 64))).is_equal(1.0)


func test_tuning_step_small_float_range_is_fine() -> void:
	assert_float(TuningFields.step_for(SCHEMA["share"], Vector2(0, 0.2))).is_equal(0.001)
	assert_float(TuningFields.step_for(SCHEMA["share"], Vector2(0, 1))).is_equal(0.01)
	assert_float(TuningFields.step_for(SCHEMA["speed"], Vector2(0, 300))).is_equal(1.0)


func test_tuning_apply_int_field_rounds() -> void:
	var def := FeelDef.new()
	TuningFields.apply(def, "gore_droplets", FeelDef.SCHEMA["gore_droplets"], 12.6)
	assert_int(def.gore_droplets).is_equal(13)


func test_tuning_apply_clamps_to_schema_limits() -> void:
	var def := FeelDef.new()
	TuningFields.apply(def, "shake_fire", FeelDef.SCHEMA["shake_fire"], 3.0)
	assert_float(def.shake_fire).is_equal(1.0)
	TuningFields.apply(def, "shake_fire", FeelDef.SCHEMA["shake_fire"], -1.0)
	assert_float(def.shake_fire).is_equal(0.0)


func test_tuning_save_dict_keeps_strings_and_writes_whole_numbers_as_ints() -> void:
	var weapon: WeaponDef = TestDefs.weapon({ "fire_rate": 15.0, "spread_degrees": 7.5 })
	var original := { "id": "test_gun", "fire_rate": 10.0, "spread_degrees": 3.0 }
	var out: Dictionary = TuningFields.save_dict(original, weapon, WeaponDef.SCHEMA)
	assert_str(out["id"]).is_equal("test_gun")
	assert_int(typeof(out["fire_rate"])).is_equal(TYPE_INT)
	assert_int(out["fire_rate"]).is_equal(15)
	assert_float(out["spread_degrees"]).is_equal(7.5)


func test_tuning_save_dict_does_not_add_fields_missing_from_original() -> void:
	var out: Dictionary = TuningFields.save_dict(
		{ "fire_rate": 1.0 },
		TestDefs.weapon(),
		WeaponDef.SCHEMA,
	)
	assert_array(out.keys()).is_equal(["fire_rate"])


func test_tuning_save_dict_does_not_change_original() -> void:
	var original := { "fire_rate": 10.0 }
	TuningFields.save_dict(original, TestDefs.weapon({ "fire_rate": 20.0 }), WeaponDef.SCHEMA)
	assert_float(original["fire_rate"]).is_equal(10.0)


func test_tuning_write_valid_data_round_trips() -> void:
	var data := { "id": "x", "speed": 120, "share": 0.25, "count": 3 }
	assert_str(TuningFields.write(_out_path(), data, SCHEMA)).is_empty()
	var errors := PackedStringArray()
	var back: Dictionary = GameData.read_json(_out_path(), errors)
	assert_float(back["share"]).is_equal(0.25)
	assert_float(back["speed"]).is_equal(120.0)


func test_tuning_write_invalid_data_is_refused_with_reason() -> void:
	var data := { "id": "x", "speed": 120, "share": 4.0, "count": 3 }
	assert_str(TuningFields.write(_out_path(), data, SCHEMA)).contains("share")
	assert_bool(FileAccess.file_exists(_out_path())).is_false()


## Bug (2026-12-10): Save rewrote untouched files because 1.0 read from JSON
## never equalled the 1 it would write, so every file looked changed.
func test_tuning_save_dict_untouched_whole_floats_is_no_change() -> void:
	var original := { "id": "test_gun", "fire_rate": 15.0, "spread_degrees": 3.0 }
	var weapon: WeaponDef = TestDefs.weapon({ "fire_rate": 15.0, "spread_degrees": 3.0 })
	var out: Dictionary = TuningFields.save_dict(original, weapon, WeaponDef.SCHEMA)
	assert_bool(out == original).is_true()


func test_tuning_save_dict_keeps_untouched_values_as_written() -> void:
	var original := { "fire_rate": 15.0, "spread_degrees": 3.0 }
	var weapon: WeaponDef = TestDefs.weapon({ "fire_rate": 20.0, "spread_degrees": 3.0 })
	var out: Dictionary = TuningFields.save_dict(original, weapon, WeaponDef.SCHEMA)
	assert_int(typeof(out["spread_degrees"])).is_equal(TYPE_FLOAT)
	assert_float(out["spread_degrees"]).is_equal(3.0)
	assert_int(out["fire_rate"]).is_equal(20)
