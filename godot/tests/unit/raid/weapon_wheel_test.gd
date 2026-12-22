extends GdUnitTestSuite


func test_wheel_one_flick_is_one_switch() -> void:
	var wheel := WeaponWheel.new(0.2)
	for k: int in 5:
		wheel.turn(1)
	assert_int(wheel.tick(0.016)).is_equal(1)
	wheel.turn(1)
	assert_int(wheel.tick(0.016)).is_equal(0)


func test_wheel_listens_again_once_still() -> void:
	var wheel := WeaponWheel.new(0.2)
	wheel.turn(1)
	wheel.tick(0.1)
	# Still spinning: the wait starts over.
	wheel.turn(1)
	wheel.tick(0.15)
	wheel.turn(-1)
	assert_int(wheel.tick(0.21)).is_equal(0)
	wheel.turn(-1)
	assert_int(wheel.tick(0.016)).is_equal(-1)


func test_armament_slot_along_wraps_and_skips_empty() -> void:
	var both := Armament.new(TestDefs.weapon(), TestDefs.weapon())
	assert_int(both.slot_along(1)).is_equal(1)
	both.select(1)
	assert_int(both.slot_along(1)).is_equal(0)
	assert_int(both.slot_along(-1)).is_equal(0)
	assert_int(Armament.new(TestDefs.weapon()).slot_along(1)).is_equal(0)
