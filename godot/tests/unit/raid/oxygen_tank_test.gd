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


func test_oxygen_calls_out_at_half_quarter_and_tenth() -> void:
	var tank := OxygenTank.new(200.0, 50.0, 4.0)
	var called: Array[int] = []
	for i: int in 199:
		tank.tick(1.0)
		if tank.just_called > 0:
			called.append(tank.just_called)
			tank.just_called = 0
	assert_array(called).is_equal([50, 25, 10])


func test_oxygen_counts_the_last_ten_seconds() -> void:
	var tank := OxygenTank.new(12.0, 3.0, 4.0)
	var counted: Array[int] = []
	for i: int in 24:
		tank.tick(0.5)
		if tank.just_counted > 0:
			counted.append(tank.just_counted)
			tank.just_counted = 0
	assert_array(counted).is_equal([10, 9, 8, 7, 6, 5, 4, 3, 2, 1])


func test_oxygen_add_stops_at_a_full_tank() -> void:
	var tank := OxygenTank.new(100.0, 25.0, 4.0)
	tank.tick(10.0)
	assert_float(tank.add(20.0)).is_equal(10.0)
	assert_float(tank.seconds_left).is_equal(100.0)


func test_oxygen_add_after_running_out_stops_the_damage() -> void:
	var tank := OxygenTank.new(1.0, 0.5, 4.0)
	tank.tick(1.0)
	tank.tick(0.9)
	tank.add(1.0)
	assert_bool(tank.is_out()).is_false()
	assert_float(tank.tick(0.5)).is_equal(0.0)


func test_oxygen_enlarge_keeps_the_tank_full_and_the_low_share() -> void:
	var tank := OxygenTank.new(200.0, 50.0, 4.0)
	tank.enlarge(20.0)
	assert_float(tank.fraction()).is_equal(1.0)
	assert_float(tank.low_seconds).is_equal_approx(55.0, 0.001)


func test_oxygen_fraction_of_an_empty_tank_is_zero() -> void:
	assert_float(OxygenTank.new(0.0, 0.0, 4.0).fraction()).is_equal(0.0)


## The reactor core's leak (Draft 68): air goes faster, choking does not.
func test_oxygen_rate_drains_faster_but_does_not_hurt_more() -> void:
	var tank := OxygenTank.new(10.0, 3.0, 4.0)
	tank.rate = 2.0
	tank.tick(1.0)
	assert_float(tank.seconds_left).is_equal(8.0)
	tank.seconds_left = 0.0
	assert_float(tank.tick(0.5)).is_equal(0.0)
	assert_float(tank.tick(0.5)).is_equal(4.0)
