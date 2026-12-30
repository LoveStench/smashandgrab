extends GdUnitTestSuite
## The guns' own bus: bass lift and limiter, feeding Effects so the player's
## effects volume still rules it.


func test_gun_bus_guns_and_impacts_feed_the_effects_bus() -> void:
	for name: StringName in [GunBus.GUNS, GunBus.IMPACTS]:
		var bus: int = AudioServer.get_bus_index(name)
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


func test_gun_bus_shots_and_impacts_do_not_share_a_limiter() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in ["rifle_shot", "shotgun_shot", "minigun_shot"]:
		assert_str(cues[id].bus).override_failure_message(id).is_equal(String(GunBus.GUNS))
	for id: String in ["enemy_hit", "gore_splat", "rocket_blast"]:
		assert_str(cues[id].bus).override_failure_message(id).is_equal(String(GunBus.IMPACTS))
	for id: String in ["player_hurt", "wave_warning", "ui_select"]:
		assert_str(cues[id].bus).override_failure_message(id).is_equal("")


func test_gun_bus_check_names_the_bus_with_a_bad_number() -> void:
	assert_array(GunBus.check(GameData.gun_bus())).is_empty()
	var bad: Dictionary = GameData.gun_bus().duplicate(true)
	bad["Impacts"]["bass_db"] = 99
	assert_array(GunBus.check(bad)).has_size(1)
	assert_str(GunBus.check(bad)[0]).starts_with("Impacts")
