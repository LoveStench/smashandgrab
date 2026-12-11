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

# Draft 28: the meter drains when it is quiet, never below the base threat;
# an angered horde drains at its own rate whatever you kill, then calms.


func _draining(start: float = 25.0) -> ThreatMeter:
	var meter := ThreatMeter.new(start, 90.0)
	meter.quiet_seconds = 4.0
	meter.drain_rate = 1.0
	meter.angered_drain_rate = 5.0
	return meter


func _run_for(meter: ThreatMeter, seconds: float, kill_every: float = 0.0) -> void:
	var t: float = 0.0
	var since_kill: float = 0.0
	while t < seconds:
		meter.tick(0.1)
		t += 0.1
		since_kill += 0.1
		if kill_every > 0.0 and since_kill >= kill_every:
			since_kill = 0.0
			meter.add(1.0)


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


func test_threat_angered_drains_even_while_killing() -> void:
	var meter: ThreatMeter = _draining(85.0)
	meter.add(10.0)
	_run_for(meter, 1.5, 0.2)
	assert_bool(meter.is_angered()).is_true()
	assert_float(meter.value).is_between(87.0, 88.0)


func test_threat_add_ignored_while_angered() -> void:
	var meter: ThreatMeter = _draining(85.0)
	meter.add(10.0)
	meter.add(5.0)
	assert_float(meter.value).is_equal(95.0)


func test_threat_angered_holds_below_line_until_base() -> void:
	var meter: ThreatMeter = _draining(25.0)
	meter.add(70.0)
	_run_for(meter, 6.0)
	assert_float(meter.value).is_less(90.0)
	assert_bool(meter.is_angered()).is_true()


func test_threat_angered_calms_once_at_base() -> void:
	var meter: ThreatMeter = _draining(85.0)
	meter.add(10.0)
	_run_for(meter, 2.5)
	assert_bool(meter.is_angered()).is_false()
	assert_bool(meter.just_calmed).is_true()
	assert_float(meter.value).is_equal(85.0)


func test_threat_builds_again_after_calming() -> void:
	var meter: ThreatMeter = _draining(85.0)
	meter.add(10.0)
	_run_for(meter, 2.5)
	meter.just_angered = false
	meter.add(6.0)
	assert_float(meter.value).is_equal(91.0)
	assert_bool(meter.just_angered).is_true()


func test_threat_angered_with_zero_rate_stays_angered() -> void:
	var meter := ThreatMeter.new(85.0, 90.0)
	meter.add(10.0)
	_run_for(meter, 30.0)
	assert_bool(meter.is_angered()).is_true()
