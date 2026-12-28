extends GdUnitTestSuite


func _clock() -> WaveClock:
	var clock := WaveClock.new(WaveDef.new())
	clock.wave_size = 20
	return clock


## Ticks a tenth of a second at a time; returns the phases that began.
func _run(clock: WaveClock, seconds: float, hot: bool, standing: int) -> Array[int]:
	var began: Array[int] = []
	for k: int in roundi(seconds * 10.0):
		clock.tick(0.1, hot, standing)
		if clock.began != WaveClock.Phase.IDLE:
			began.append(clock.began)
	return began


func test_wave_clock_cold_never_starts() -> void:
	assert_array(_run(_clock(), 30.0, false, 0)).is_empty()


func test_wave_clock_warns_then_fights_then_breathes() -> void:
	var began: Array[int] = _run(_clock(), 9.5, true, 20)
	assert_array(began).is_equal(
		[WaveClock.Phase.WARN, WaveClock.Phase.FIGHT, WaveClock.Phase.BREATH]
	)


func test_wave_clock_dead_wave_breathes_sooner_but_not_at_once() -> void:
	var clock: WaveClock = _clock()
	_run(clock, 1.2, true, 0)
	assert_array(_run(clock, 3.0, true, 0)).is_empty()
	assert_array(_run(clock, 0.8, true, 0)).is_equal([WaveClock.Phase.BREATH])


func test_wave_clock_next_wave_follows_the_breath() -> void:
	var clock: WaveClock = _clock()
	_run(clock, 9.5, true, 20)
	assert_bool(clock.breathing()).is_true()
	assert_array(_run(clock, 3.2, true, 20)).is_equal([WaveClock.Phase.WARN])


func test_wave_clock_stop_ends_a_breath() -> void:
	var clock: WaveClock = _clock()
	_run(clock, 9.5, true, 20)
	clock.stop()
	assert_bool(clock.breathing()).is_false()


func test_wave_clock_held_keeps_the_fight_on() -> void:
	var clock: WaveClock = _clock()
	_run(clock, 1.2, true, 20)
	for k: int in 200:
		clock.tick(0.1, true, 0, true)
	assert_bool(clock.breathing()).is_false()
	_run(clock, 0.2, true, 0)
	assert_bool(clock.breathing()).is_true()
