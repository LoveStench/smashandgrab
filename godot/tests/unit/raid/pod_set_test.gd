extends GdUnitTestSuite
## Emergency life pods (Draft 40): set off by hand, count down wherever you
## are, then wait; boarding is a moment in a half circle out from the wall.

const POD := Vector2(500, 500)
const OTHER := Vector2(900, 500)
const AWAY := Vector2(100, 100)
const IN_ZONE := Vector2(520, 450)

var _pods: PodSet


func before_test() -> void:
	var def := RaidDef.new()
	def.pod_seconds = 10.0
	def.pod_radius = 96.0
	def.pod_board_seconds = 1.0
	def.pod_reach = 64.0
	var at: Array[Vector2] = [POD, OTHER]
	# Both are set into the wall below them, facing up.
	var facings: Array[Vector2] = [Vector2.UP, Vector2.UP]
	_pods = PodSet.new(at, def, facings)


func _stay(at: Vector2, seconds: float) -> void:
	for i: int in roundi(seconds * 10.0):
		_pods.tick(0.1, at)


func test_pod_does_nothing_until_set_off() -> void:
	_stay(POD, 30.0)
	assert_bool(_pods.alarm_active()).is_false()
	assert_int(_pods.launched).is_equal(PodSet.NONE)
	assert_array(_pods.event_ids).is_empty()


func test_pod_in_reach_only_within_the_button_distance() -> void:
	assert_int(_pods.in_reach(POD + Vector2(0, -60))).is_equal(0)
	assert_int(_pods.in_reach(POD + Vector2(0, -70))).is_equal(PodSet.NONE)
	assert_int(_pods.in_reach(OTHER)).is_equal(1)


func test_pod_start_sounds_the_alarm() -> void:
	assert_bool(_pods.start(0)).is_true()
	assert_bool(_pods.alarm_active()).is_true()
	assert_array(_pods.event_ids).is_equal([&"pod_alarm_start"])


func test_pod_start_makes_the_others_go_dead() -> void:
	_pods.start(0)
	assert_int(_pods.in_reach(OTHER)).is_equal(PodSet.NONE)
	assert_bool(_pods.start(1)).is_false()
	assert_int(_pods.active).is_equal(0)


func test_pod_start_unknown_index_is_refused() -> void:
	assert_bool(_pods.start(5)).is_false()
	assert_bool(_pods.start(-1)).is_false()


func test_pod_counts_down_while_you_are_away() -> void:
	_pods.start(0)
	_stay(AWAY, 4.0)
	assert_float(_pods.seconds_left()).is_equal_approx(6.0, 0.001)
	assert_float(_pods.progress()).is_equal_approx(0.4, 0.001)
	assert_bool(_pods.ready).is_false()


func test_pod_alarm_ticks_each_second() -> void:
	_pods.start(0)
	_stay(AWAY, 3.05)
	assert_int(_pods.event_ids.count(&"pod_alarm_tick")).is_equal(3)


func test_pod_ready_waits_for_as_long_as_you_like() -> void:
	_pods.start(0)
	_stay(AWAY, 70.1)
	assert_bool(_pods.ready).is_true()
	assert_int(_pods.event_ids.count(&"pod_ready")).is_equal(1)
	assert_int(_pods.launched).is_equal(PodSet.NONE)
	assert_float(_pods.waited).is_greater(59.0)


func test_pod_standing_in_the_zone_before_ready_does_not_board() -> void:
	_pods.start(0)
	_stay(IN_ZONE, 9.5)
	assert_int(_pods.launched).is_equal(PodSet.NONE)
	assert_bool(_pods.is_boarding()).is_false()


func test_pod_boards_after_a_moment_in_the_zone() -> void:
	_pods.start(0)
	_stay(AWAY, 10.2)
	_stay(IN_ZONE, 0.8)
	assert_int(_pods.launched).is_equal(PodSet.NONE)
	assert_bool(_pods.is_boarding()).is_true()
	_stay(IN_ZONE, 0.4)
	assert_int(_pods.launched).is_equal(0)
	assert_array(_pods.event_ids).contains([&"extraction"])


func test_pod_leaving_the_zone_starts_boarding_again() -> void:
	_pods.start(0)
	_stay(AWAY, 10.2)
	_stay(IN_ZONE, 0.8)
	_stay(AWAY, 0.1)
	assert_bool(_pods.is_boarding()).is_false()
	_stay(IN_ZONE, 0.8)
	assert_int(_pods.launched).is_equal(PodSet.NONE)


func test_pod_zone_is_a_half_circle_out_from_the_wall() -> void:
	var wall: Vector2 = _pods.zone_origin(0)
	assert_vector(wall).is_equal(POD + Vector2(0, 16))
	assert_bool(_pods.in_zone(0, wall + Vector2(0, -95))).is_true()
	assert_bool(_pods.in_zone(0, wall + Vector2(90, -5))).is_true()
	assert_bool(_pods.in_zone(0, wall + Vector2(0, -97))).is_false()
	assert_bool(_pods.in_zone(0, wall + Vector2(0, 20))).is_false()


func test_pod_without_a_wall_has_a_full_circle() -> void:
	var at: Array[Vector2] = [POD]
	var pods := PodSet.new(at, RaidDef.new())
	assert_bool(pods.in_zone(0, POD + Vector2(0, 50))).is_true()
	assert_bool(pods.in_zone(0, POD + Vector2(0, -50))).is_true()


func test_pod_pointed_is_the_nearest_then_the_one_set_off() -> void:
	assert_int(_pods.pointed(OTHER)).is_equal(1)
	_pods.start(0)
	assert_int(_pods.pointed(OTHER)).is_equal(0)


func test_pod_pointed_with_no_pods_is_none() -> void:
	var none: Array[Vector2] = []
	assert_int(PodSet.new(none, RaidDef.new()).pointed(POD)).is_equal(PodSet.NONE)
