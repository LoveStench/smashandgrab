extends GdUnitTestSuite
## The guns' own bus: bass lift and limiter, feeding Effects so the player's
## effects volume still rules it.


func test_gun_bus_feeds_the_effects_bus() -> void:
	var bus: int = AudioServer.get_bus_index(GunBus.NAME)
	assert_int(bus).is_greater(0)
	assert_str(String(AudioServer.get_bus_send(bus))).is_equal(String(Settings.EFFECTS))
	assert_int(AudioServer.get_bus_effect_count(bus)).is_equal(2)


func test_gun_bus_build_twice_adds_one_bus() -> void:
	var before: int = AudioServer.bus_count
	GunBus.build(GameData.gun_bus(), Settings.EFFECTS)
	assert_int(AudioServer.bus_count).is_equal(before)


func test_gun_bus_shelf_gain_is_half_the_decibels() -> void:
	assert_float(GunBus.shelf_gain(0.0)).is_equal_approx(1.0, 0.001)
	assert_float(GunBus.shelf_gain(12.0)).is_equal_approx(1.995, 0.001)


func test_gun_bus_every_gun_shot_plays_on_it() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in ["rifle_shot", "minigun_shot", "enemy_hit", "gore_splat", "rocket_blast"]:
		assert_str(cues[id].bus).override_failure_message(id).is_equal(String(GunBus.NAME))
	for id: String in ["player_hurt", "wave_warning", "ui_select"]:
		assert_str(cues[id].bus).override_failure_message(id).is_equal("")
