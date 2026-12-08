extends GdUnitTestSuite


func test_oxygen_counts_down_without_damage() -> void:
	var tank := OxygenTank.new(10.0, 3.0, 4.0)
	assert_float(tank.tick(1.0)).is_equal(0.0)
	assert_float(tank.seconds_left).is_equal(9.0)


func test_oxygen_low_line_warns_once() -> void:
	var tank := OxygenTank.new(4.0, 3.0, 4.0)
	tank.tick(1.5)
	assert_bool(tank.just_low).is_true()
	tank.just_low = false
	tank.tick(0.5)
	assert_bool(tank.just_low).is_false()


func test_oxygen_out_flags_once_then_deals_damage_per_second() -> void:
	var tank := OxygenTank.new(1.0, 0.5, 4.0)
	tank.tick(1.0)
	assert_bool(tank.just_out).is_true()
	assert_float(tank.tick(0.5)).is_equal(0.0)
	assert_float(tank.tick(0.5)).is_equal(4.0)


func test_oxygen_out_total_damage_matches_rate() -> void:
	var tank := OxygenTank.new(0.0, 0.0, 4.0)
	var total: float = 0.0
	for i: int in 300:
		total += tank.tick(1.0 / 60.0)
	assert_float(total).is_equal(20.0)


func test_oxygen_never_goes_negative() -> void:
	var tank := OxygenTank.new(1.0, 0.5, 4.0)
	tank.tick(5.0)
	assert_float(tank.seconds_left).is_equal(0.0)


func test_oxygen_zero_start_is_out_at_once() -> void:
	assert_bool(OxygenTank.new(0.0, 0.0, 4.0).is_out()).is_true()
