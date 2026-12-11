extends GdUnitTestSuite
## PowerUps (Stage 6, D10): they pop out, then fly to the ship.


func test_power_ups_pop_upward_before_homing() -> void:
	var ups := PowerUps.new()
	ups.add(Vector2(100, 100), "dmg")
	ups.step(0.1, Vector2(100, 400), EntryDef.new())
	assert_float(ups.positions[0].y).is_less(100.0)


func test_power_ups_fly_to_the_ship_and_are_collected() -> void:
	var ups := PowerUps.new()
	ups.add(Vector2(100, 100), "dmg")
	var got: Array[String] = []
	for k: int in 120:
		got.append_array(ups.step(1.0 / 60.0, Vector2(100, 400), EntryDef.new()))
	assert_array(got).is_equal(["dmg"])
	assert_int(ups.count()).is_equal(0)


func test_power_ups_cap_refuses_extras() -> void:
	var ups := PowerUps.new()
	for k: int in PowerUps.CAP:
		ups.add(Vector2.ZERO, "dmg")
	assert_bool(ups.add(Vector2.ZERO, "dmg")).is_false()


func test_power_ups_clear_removes_all() -> void:
	var ups := PowerUps.new()
	ups.add(Vector2.ZERO, "dmg")
	ups.clear()
	assert_int(ups.count()).is_equal(0)
