extends GdUnitTestSuite

const POD := Vector2(500, 500)
const AWAY := Vector2(100, 100)

var _pods: PodSet


func before_test() -> void:
	var def := RaidDef.new()
	def.pod_seconds = 10.0
	def.pod_radius = 48.0
	def.alarm_linger = 4.0
	var at: Array[Vector2] = [POD]
	_pods = PodSet.new(at, def)


func _stay(at: Vector2, seconds: float) -> void:
	for i: int in roundi(seconds * 10.0):
		_pods.tick(0.1, at)


func test_entering_zone_starts_alarm() -> void:
	_pods.tick(0.1, POD)
	assert_bool(_pods.alarm_active()).is_true()
	assert_array(_pods.event_ids).contains([&"pod_alarm_start"])


func test_alarm_ticks_each_second() -> void:
	_stay(POD, 3.05)
	assert_int(_pods.event_ids.count(&"pod_alarm_tick")).is_equal(3)


func test_staying_full_timer_launches_pod() -> void:
	_stay(POD, 10.1)
	assert_int(_pods.launched).is_equal(0)
	assert_array(_pods.event_ids).contains([&"extraction"])


func test_leaving_pauses_timer_and_keeps_progress() -> void:
	_stay(POD, 4.0)
	_stay(AWAY, 2.0)
	assert_float(_pods.progress[0]).is_equal_approx(4.0, 0.001)
	_stay(POD, 6.1)
	assert_int(_pods.launched).is_equal(0)


func test_alarm_lingers_after_leaving_then_ends() -> void:
	_stay(POD, 1.0)
	_stay(AWAY, 3.0)
	assert_bool(_pods.alarm_active()).is_true()
	_stay(AWAY, 1.5)
	assert_bool(_pods.alarm_active()).is_false()
	assert_array(_pods.event_ids).contains([&"pod_alarm_end"])


func test_pod_at_outside_zone_is_minus_one() -> void:
	assert_int(_pods.pod_at(AWAY)).is_equal(-1)
	assert_int(_pods.pod_at(POD + Vector2(40, 0))).is_equal(0)
