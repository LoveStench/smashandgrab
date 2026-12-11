extends GdUnitTestSuite
## Damage feedback rules (Draft 29): hit flash, lagging health chunk and the
## low-health heartbeat.


func _feel() -> FeelDef:
	var feel := FeelDef.new()
	feel.hurt_flash_min = 0.4
	feel.hurt_flash_scale = 4.0
	feel.hurt_flash_time = 0.2
	feel.hurt_lag_delay = 0.4
	feel.hurt_lag_drain = 1.0
	feel.low_health_fraction = 0.3
	feel.low_health_beat = 0.8
	return feel


func _hurt() -> HurtFeedback:
	var hurt := HurtFeedback.new(_feel())
	hurt.set_health(100.0, 100.0)
	return hurt


func _run(hurt: HurtFeedback, seconds: float) -> void:
	for i: int in roundi(seconds * 100.0):
		hurt.tick(0.01)


func test_hurt_small_hit_flashes_at_minimum_plus_share() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(95.0, 100.0)
	assert_float(hurt.flash).is_equal_approx(0.6, 0.0001)


func test_hurt_big_hit_flash_caps_at_one() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(40.0, 100.0)
	assert_float(hurt.flash).is_equal(1.0)


func test_hurt_flash_fades_out_over_flash_time() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(40.0, 100.0)
	_run(hurt, 0.25)
	assert_float(hurt.flash).is_equal(0.0)


func test_hurt_zero_flash_time_never_flashes_after_a_tick() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.feel.hurt_flash_time = 0.0
	hurt.set_health(40.0, 100.0)
	hurt.tick(0.01)
	assert_float(hurt.flash).is_equal(0.0)


func test_hurt_heal_does_not_flash() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(50.0, 100.0)
	_run(hurt, 1.0)
	hurt.set_health(90.0, 100.0)
	assert_float(hurt.flash).is_equal(0.0)
	assert_float(hurt.trail).is_equal(0.9)


func test_hurt_lost_chunk_holds_then_drains() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(60.0, 100.0)
	_run(hurt, 0.3)
	assert_float(hurt.trail).is_equal(1.0)
	_run(hurt, 0.3)
	assert_float(hurt.trail).is_between(0.75, 0.9)
	_run(hurt, 1.0)
	assert_float(hurt.trail).is_equal(0.6)


func test_hurt_second_hit_keeps_the_chunk_from_the_first() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(80.0, 100.0)
	_run(hurt, 0.1)
	hurt.set_health(60.0, 100.0)
	assert_float(hurt.trail).is_equal(1.0)
	assert_float(hurt.fraction).is_equal(0.6)


func test_hurt_zero_max_health_is_safe() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(0.0, 0.0)
	assert_float(hurt.fraction).is_equal(0.0)


func test_hurt_low_at_and_below_line_only() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(31.0, 100.0)
	assert_bool(hurt.is_low()).is_false()
	hurt.set_health(30.0, 100.0)
	assert_bool(hurt.is_low()).is_true()


func test_hurt_dead_is_not_low() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(0.0, 100.0)
	assert_bool(hurt.is_low()).is_false()


func test_hurt_low_health_beats_on_the_interval() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(20.0, 100.0)
	_run(hurt, 2.0)
	assert_int(hurt.beats).is_equal(3)


func test_hurt_no_beats_above_the_line() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(50.0, 100.0)
	_run(hurt, 3.0)
	assert_int(hurt.beats).is_equal(0)
	assert_float(hurt.pulse()).is_equal(0.0)


func test_hurt_beats_stop_once_healed() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(20.0, 100.0)
	_run(hurt, 0.1)
	hurt.set_health(80.0, 100.0)
	var before: int = hurt.beats
	_run(hurt, 2.0)
	assert_int(hurt.beats).is_equal(before)


func test_hurt_pulse_peaks_on_the_beat_and_fades() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.set_health(20.0, 100.0)
	hurt.tick(0.01)
	assert_float(hurt.pulse()).is_greater(0.95)
	_run(hurt, 0.6)
	assert_float(hurt.pulse()).is_less(0.3)


func test_hurt_stim_pulses_then_fades() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.feel.stim_flash_time = 0.4
	hurt.stim()
	assert_float(hurt.stim_flash).is_equal(1.0)
	_run(hurt, 0.2)
	assert_float(hurt.stim_flash).is_between(0.45, 0.55)
	_run(hurt, 0.3)
	assert_float(hurt.stim_flash).is_equal(0.0)


func test_hurt_stim_zero_time_clears_on_tick() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.feel.stim_flash_time = 0.0
	hurt.stim()
	hurt.tick(0.01)
	assert_float(hurt.stim_flash).is_equal(0.0)


func test_hurt_stim_does_not_flash_red() -> void:
	var hurt: HurtFeedback = _hurt()
	hurt.stim()
	assert_float(hurt.flash).is_equal(0.0)
