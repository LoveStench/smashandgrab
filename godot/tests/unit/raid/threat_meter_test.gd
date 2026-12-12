extends GdUnitTestSuite


func test_threat_starts_at_base_fill() -> void:
	assert_float(ThreatMeter.new(25.0, 90.0).value).is_equal(25.0)


func test_threat_start_is_clamped_to_meter() -> void:
	assert_float(ThreatMeter.new(140.0, 90.0).value).is_equal(100.0)
	assert_float(ThreatMeter.new(-5.0, 90.0).value).is_equal(0.0)


func test_threat_add_fills_by_weight() -> void:
	var meter := ThreatMeter.new(25.0, 90.0)
	meter.add(0.15)
	meter.add(3.0)
	assert_float(meter.value).is_equal_approx(28.15, 0.0001)


func test_threat_add_negative_or_zero_is_ignored() -> void:
	var meter := ThreatMeter.new(25.0, 90.0)
	meter.add(-10.0)
	meter.add(0.0)
	assert_float(meter.value).is_equal(25.0)


func test_threat_caps_at_full() -> void:
	var meter := ThreatMeter.new(95.0, 90.0)
	meter.add(50.0)
	assert_float(meter.value).is_equal(100.0)


func test_threat_past_line_angers_horde_once() -> void:
	var meter := ThreatMeter.new(89.0, 90.0)
	assert_bool(meter.is_angered()).is_false()
	meter.add(2.0)
	assert_bool(meter.is_angered()).is_true()
	assert_bool(meter.just_angered).is_true()
	meter.just_angered = false
	meter.add(2.0)
	assert_bool(meter.just_angered).is_false()


func test_threat_past_warning_line_warns_once() -> void:
	var meter := ThreatMeter.new(70.0, 90.0, 75.0)
	meter.add(4.0)
	assert_bool(meter.just_warned).is_false()
	meter.add(2.0)
	assert_bool(meter.just_warned).is_true()
	meter.just_warned = false
	meter.add(2.0)
	assert_bool(meter.just_warned).is_false()


func test_threat_starting_past_warning_line_does_not_warn() -> void:
	var meter := ThreatMeter.new(80.0, 90.0, 75.0)
	meter.add(1.0)
	assert_bool(meter.just_warned).is_false()


func test_threat_never_decays() -> void:
	var run := RaidRun.new(_def(), [], 1)
	run.threat.add(10.0)
	for i: int in 600:
		run.tick(1.0 / 60.0, Vector2(-999, -999))
	assert_float(run.threat.value).is_equal(35.0)


func _def() -> RaidDef:
	var def := RaidDef.new()
	def.threat_start = 25.0
	return def

# Draft 28: the meter can drain when it is quiet, never below the base threat.


func _draining(start: float = 25.0) -> ThreatMeter:
	var meter := ThreatMeter.new(start, 90.0)
	meter.quiet_seconds = 4.0
	meter.drain_rate = 1.0
	return meter


func _run_for(meter: ThreatMeter, seconds: float) -> void:
	for k: int in roundi(seconds * 10.0):
		meter.tick(0.1)


func test_threat_tick_holds_until_quiet_delay_passes() -> void:
	var meter: ThreatMeter = _draining()
	meter.add(20.0)
	_run_for(meter, 3.5)
	assert_float(meter.value).is_equal(45.0)


func test_threat_tick_drains_after_quiet_delay() -> void:
	var meter: ThreatMeter = _draining()
	meter.add(20.0)
	_run_for(meter, 9.0)
	assert_float(meter.value).is_between(39.0, 41.0)


func test_threat_add_resets_quiet_clock() -> void:
	var meter: ThreatMeter = _draining()
	meter.add(20.0)
	_run_for(meter, 3.0)
	meter.add(1.0)
	_run_for(meter, 3.0)
	assert_float(meter.value).is_equal(46.0)


func test_threat_drain_stops_at_base_threat() -> void:
	var meter: ThreatMeter = _draining()
	meter.add(5.0)
	_run_for(meter, 60.0)
	assert_float(meter.value).is_equal(25.0)


func test_threat_zero_rates_never_drain() -> void:
	var meter := ThreatMeter.new(25.0, 90.0)
	meter.add(20.0)
	_run_for(meter, 60.0)
	assert_float(meter.value).is_equal(45.0)


func test_threat_add_ignored_while_angered() -> void:
	var meter: ThreatMeter = _draining(85.0)
	meter.add(10.0)
	meter.add(5.0)
	assert_float(meter.value).is_equal(95.0)

# Draft 39: an angered horde is beaten by kills, not by time; then threat is
# locked for a cool-off, and the peak is kept for loot.


func _angered() -> ThreatMeter:
	var meter := ThreatMeter.new(40.0, 90.0)
	meter.horde_size = 3
	meter.cool_seconds = 5.0
	meter.add(55.0)
	return meter


func test_threat_angered_never_calms_by_waiting() -> void:
	var meter: ThreatMeter = _angered()
	_run_for(meter, 120.0)
	assert_bool(meter.is_angered()).is_true()
	assert_float(meter.fraction()).is_equal(1.0)


func test_threat_angered_meter_empties_with_kills() -> void:
	var meter: ThreatMeter = _angered()
	assert_bool(meter.horde_kill()).is_false()
	assert_int(meter.horde_left).is_equal(2)
	assert_float(meter.fraction()).is_equal_approx(2.0 / 3.0, 0.001)


func test_threat_horde_beaten_returns_to_base_and_keeps_the_peak() -> void:
	var meter: ThreatMeter = _angered()
	for k: int in 3:
		meter.horde_kill()
	assert_bool(meter.is_angered()).is_false()
	assert_bool(meter.just_calmed).is_true()
	assert_int(meter.beaten).is_equal(1)
	assert_float(meter.value).is_equal(40.0)
	assert_float(meter.peak).is_equal(95.0)


func test_threat_locked_during_cool_off_then_builds_again() -> void:
	var meter: ThreatMeter = _angered()
	for k: int in 3:
		meter.horde_kill()
	meter.add(60.0)
	assert_float(meter.value).is_equal(40.0)
	_run_for(meter, 5.1)
	assert_bool(meter.is_cooling()).is_false()
	meter.add(10.0)
	assert_float(meter.value).is_equal(50.0)


func test_threat_horde_kill_when_calm_does_nothing() -> void:
	var meter := ThreatMeter.new(40.0, 90.0)
	assert_bool(meter.horde_kill()).is_false()
	assert_float(meter.value).is_equal(40.0)
