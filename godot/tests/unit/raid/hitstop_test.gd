extends GdUnitTestSuite

const TICK := 1.0 / 60.0


func _frozen_ticks(stop: Hitstop, max_ticks: int = 60) -> int:
	var frozen: int = 0
	for i: int in max_ticks:
		if stop.tick(TICK):
			frozen += 1
	return frozen


func test_hitstop_request_one_tick_freezes_one_tick() -> void:
	var stop := Hitstop.new()
	assert_bool(stop.request(0.017, 0.0)).is_true()
	assert_int(_frozen_ticks(stop)).is_equal(1)


func test_hitstop_request_three_ticks_freezes_three_ticks() -> void:
	var stop := Hitstop.new()
	stop.request(0.05, 0.0)
	assert_int(_frozen_ticks(stop)).is_equal(3)


func test_hitstop_request_zero_is_refused() -> void:
	var stop := Hitstop.new()
	assert_bool(stop.request(0.0, 0.0)).is_false()
	assert_bool(stop.tick(TICK)).is_false()


func test_hitstop_request_inside_min_interval_is_refused() -> void:
	var stop := Hitstop.new()
	stop.request(0.017, 0.25)
	_frozen_ticks(stop, 3)
	assert_bool(stop.request(0.017, 0.25)).is_false()


func test_hitstop_request_after_min_interval_is_granted() -> void:
	var stop := Hitstop.new()
	stop.request(0.017, 0.25)
	_frozen_ticks(stop, 20)
	assert_bool(stop.request(0.017, 0.25)).is_true()


func test_hitstop_longer_request_extends_running_freeze() -> void:
	var stop := Hitstop.new()
	stop.request(0.017, 1.0)
	assert_bool(stop.request(0.05, 1.0)).is_true()
	assert_int(_frozen_ticks(stop)).is_equal(3)


func test_hitstop_no_request_never_freezes() -> void:
	assert_int(_frozen_ticks(Hitstop.new())).is_equal(0)
