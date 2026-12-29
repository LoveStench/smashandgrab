extends GdUnitTestSuite
## A machine's beat (Draft 86): quiet, warning, on.

const QUIET := MachineClock.State.QUIET
const TELL := MachineClock.State.TELL
const ON := MachineClock.State.ON


## 10 s: quiet to 6, warning to 9, on to 10.
func _clock(offset: float = 0.0) -> MachineClock:
	return MachineClock.new(10.0, 3.0, 1.0, offset)


func _state_at(clock: MachineClock, seconds: float) -> int:
	clock.at(seconds)
	return clock.state


func test_clock_changes_state_at_each_edge_on_every_beat() -> void:
	var clock: MachineClock = _clock()
	for beat: int in 3:
		var start: float = beat * 10.0
		assert_int(_state_at(clock, start)).is_equal(QUIET)
		assert_int(_state_at(clock, start + 5.99)).is_equal(QUIET)
		assert_int(_state_at(clock, start + 6.0)).is_equal(TELL)
		assert_int(_state_at(clock, start + 8.99)).is_equal(TELL)
		assert_int(_state_at(clock, start + 9.0)).is_equal(ON)
		assert_int(_state_at(clock, start + 9.99)).is_equal(ON)
		assert_int(clock.beat).is_equal(beat)


func test_clock_offset_moves_the_beat() -> void:
	assert_int(_state_at(_clock(6.5), 0.0)).is_equal(TELL)
	assert_int(_state_at(_clock(9.5), 0.0)).is_equal(ON)


func test_clock_progress_runs_from_nought_to_one_in_a_state() -> void:
	var clock: MachineClock = _clock()
	clock.at(7.5)
	assert_float(clock.since).is_equal_approx(1.5, 0.001)
	assert_float(clock.progress).is_equal_approx(0.5, 0.001)


func test_clock_reports_a_new_state_once() -> void:
	var clock: MachineClock = _clock()
	assert_bool(clock.at(1.0)).is_false()
	assert_bool(clock.at(6.1)).is_true()
	assert_bool(clock.at(6.2)).is_false()


func test_hauler_changes_direction_every_beat() -> void:
	var def: MachineDef = GameData.level_content().machines[MachineDef.HAULER]
	var run := MachineRun.new(MachineSite.make(MachineDef.HAULER, Rect2i(1, 1, 20, 2)), def)
	var ways: Array[int] = []
	for beat: int in 4:
		run.clock.at(beat * def.period + 0.1)
		ways.append(run.way())
	assert_array(ways).is_equal([1, -1, 1, -1])
