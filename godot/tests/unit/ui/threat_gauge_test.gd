extends GdUnitTestSuite
## The thermometer stays red while the horde is angered, even as it drains
## below the angered line (Draft 29).


func _gauge() -> ThreatGauge:
	return auto_free(ThreatGauge.new())


func test_gauge_red_while_angered_below_line() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.set_threat(0.5, 0.75, 0.9, true)
	assert_bool(gauge.fill_colour() == RaidPalette.VIGNETTE).is_true()


func test_gauge_plain_below_warning_when_calm() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.set_threat(0.5, 0.75, 0.9, false)
	assert_bool(gauge.fill_colour() == ThreatGauge.FILL).is_true()


func test_gauge_amber_past_warning_when_calm() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.set_threat(0.8, 0.75, 0.9)
	assert_bool(gauge.fill_colour() == RaidPalette.THREAT_WARNING).is_true()
