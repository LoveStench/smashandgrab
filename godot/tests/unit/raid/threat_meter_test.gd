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
