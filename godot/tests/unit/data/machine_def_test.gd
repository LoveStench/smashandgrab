extends GdUnitTestSuite
## data/machines (Draft 86): the shipped files, and what the lint catches.

const BIOMES: Array[String] = ["industrial", "science", "flesh", "biodome"]


func _data(id: String) -> Dictionary:
	return GameData.load_checked("machines/%s.json" % id, MachineDef.SCHEMA).duplicate(true)


func _problems(data: Dictionary) -> String:
	var all: PackedStringArray = DataSchema.validate(data, MachineDef.SCHEMA)
	all.append_array(MachineDef.cross_check(data, BIOMES))
	return "\n".join(all)


func test_machines_shipped_files_are_clean() -> void:
	for id: String in MachineDef.KNOWN:
		assert_str(_problems(_data(id))).is_empty()


func test_machines_every_known_one_is_in_the_level_content() -> void:
	assert_array(GameData.level_content().machines.keys()).contains_exactly_in_any_order(
		MachineDef.KNOWN
	)


func test_machines_unknown_id_is_reported() -> void:
	var data: Dictionary = _data("maw")
	data["id"] = "press"
	assert_str(_problems(data)).contains("must be one of")


func test_machines_missing_biome_is_reported() -> void:
	var data: Dictionary = _data("maw")
	data["biome"] = "swamp"
	assert_str(_problems(data)).contains("no biome file")


func test_machines_beat_shorter_than_its_warning_is_reported() -> void:
	var data: Dictionary = _data("arc_coil")
	data["period"] = 2.0
	assert_str(_problems(data)).contains("shorter than")


func test_machines_hauler_is_on_for_as_long_as_its_rail() -> void:
	var def: MachineDef = MachineDef.from_dict(_data("hauler"))
	assert_float(def.on_seconds(836.0)).is_equal_approx((836.0 + def.length) / def.speed, 0.001)


func test_generator_machines_for_stays_within_its_limits() -> void:
	var gen := GenDef.new()
	assert_int(gen.machines_for(0)).is_equal(gen.machines_fewest)
	assert_int(gen.machines_for(30)).is_equal(5)
	assert_int(gen.machines_for(500)).is_equal(gen.machines_most)
