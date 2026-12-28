extends GdUnitTestSuite
## Threat as pace (Draft 40): climbs with kills, holds for the grace, falls
## slowly, and its bands are the ranks that set loot.


func _meter(start: float = 0.0) -> ThreatMeter:
	var def := RaidDef.new()
	def.threat_grace_seconds = 2.0
	def.threat_fall_per_second = 1.5
	var meter := ThreatMeter.new(def)
	meter.add(start)
	meter.just_reached = ThreatMeter.NONE
	return meter


func _wait(meter: ThreatMeter, seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		meter.tick(1.0 / 60.0)


func test_threat_starts_empty_at_rank_c() -> void:
	var meter: ThreatMeter = _meter()
	assert_float(meter.value).is_equal(0.0)
	assert_str(meter.letter()).is_equal("C")
	assert_float(meter.amount()).is_equal(1.0)
	assert_float(meter.quality()).is_equal(0.0)


func test_threat_add_negative_or_zero_is_ignored() -> void:
	var meter: ThreatMeter = _meter(25.0)
	meter.add(-10.0)
	meter.add(0.0)
	assert_float(meter.value).is_equal(25.0)


func test_threat_caps_at_full() -> void:
	var meter: ThreatMeter = _meter(95.0)
	meter.add(50.0)
	assert_float(meter.value).is_equal(100.0)


func test_threat_holds_through_the_grace() -> void:
	var meter: ThreatMeter = _meter(50.0)
	_wait(meter, 1.9)
	assert_float(meter.value).is_equal(50.0)
	assert_bool(meter.is_falling()).is_false()


func test_threat_falls_slowly_after_the_grace() -> void:
	var meter: ThreatMeter = _meter(50.0)
	_wait(meter, 4.0)
	assert_float(meter.value).is_equal_approx(47.0, 0.1)
	assert_bool(meter.is_falling()).is_true()


func test_threat_add_restarts_the_grace() -> void:
	var meter: ThreatMeter = _meter(50.0)
	_wait(meter, 1.5)
	meter.add(1.0)
	_wait(meter, 1.5)
	assert_float(meter.value).is_equal(51.0)


func test_threat_never_falls_below_zero() -> void:
	var meter: ThreatMeter = _meter(1.0)
	_wait(meter, 10.0)
	assert_float(meter.value).is_equal(0.0)
	assert_bool(meter.is_falling()).is_false()


## DESIGN §5: about ten seconds from a full S down to A, plus the grace.
func test_threat_full_s_lasts_about_ten_seconds() -> void:
	var meter: ThreatMeter = _meter(100.0)
	_wait(meter, 11.5)
	assert_str(meter.letter()).is_equal("S")
	_wait(meter, 1.0)
	assert_str(meter.letter()).is_equal("A")


func test_threat_rank_bands_start_exactly_on_their_lines() -> void:
	var meter: ThreatMeter = _meter()
	var ranks: Array[int] = []
	for threat: float in [0.0, 29.9, 30.0, 59.9, 60.0, 84.9, 85.0, 100.0]:
		ranks.append(meter.rank_at(threat))
	assert_array(ranks).is_equal([0, 0, 1, 1, 2, 2, 3, 3])


func test_threat_rank_sets_amount_and_quality() -> void:
	var found: Array = []
	for start: float in [0.0, 30.0, 60.0, 85.0]:
		var meter: ThreatMeter = _meter(start)
		found.append([meter.letter(), meter.amount(), meter.quality()])
	assert_array(found).is_equal(
		[["C", 1.0, 0.0], ["B", 1.5, 25.0], ["A", 2.0, 50.0], ["S", 3.0, 75.0]]
	)


func test_threat_reaching_a_rank_is_flagged_once() -> void:
	var meter: ThreatMeter = _meter(29.0)
	meter.add(2.0)
	assert_int(meter.just_reached).is_equal(1)
	meter.just_reached = ThreatMeter.NONE
	meter.add(2.0)
	assert_int(meter.just_reached).is_equal(ThreatMeter.NONE)


func test_threat_dropping_a_rank_is_not_flagged() -> void:
	var meter: ThreatMeter = _meter(30.5)
	_wait(meter, 5.0)
	assert_str(meter.letter()).is_equal("C")
	assert_int(meter.just_reached).is_equal(ThreatMeter.NONE)


func test_threat_locked_neither_falls_nor_climbs() -> void:
	var meter: ThreatMeter = _meter(62.0)
	meter.lock()
	meter.add(30.0)
	_wait(meter, 30.0)
	assert_float(meter.value).is_equal(62.0)
	assert_str(meter.letter()).is_equal("A")
	assert_bool(meter.is_falling()).is_false()


func test_threat_lock_is_flagged_once() -> void:
	var meter: ThreatMeter = _meter(62.0)
	meter.lock()
	assert_bool(meter.just_locked).is_true()
	meter.just_locked = false
	meter.lock()
	assert_bool(meter.just_locked).is_false()


func test_threat_peak_keeps_the_highest() -> void:
	var meter: ThreatMeter = _meter(70.0)
	_wait(meter, 20.0)
	assert_float(meter.peak).is_equal(70.0)
	assert_float(meter.value).is_less(70.0)


func test_threat_held_does_not_fall_and_the_grace_starts_again() -> void:
	var meter := ThreatMeter.new(RaidDef.new())
	meter.add(50.0)
	meter.held = true
	meter.tick(30.0)
	assert_float(meter.value).is_equal(50.0)
	meter.held = false
	meter.tick(1.0)
	assert_float(meter.value).is_equal(50.0)
	assert_bool(meter.is_falling()).is_false()


func test_threat_meter_stir_delays_the_fall_without_adding() -> void:
	var stirred := ThreatMeter.new(RaidDef.new())
	var left := ThreatMeter.new(RaidDef.new())
	for meter: ThreatMeter in [stirred, left]:
		meter.add(50.0)
	var start: float = stirred.value
	for k: int in 100:
		stirred.stir()
		stirred.tick(0.2)
		left.tick(0.2)
	assert_float(stirred.value).is_equal(start)
	assert_float(left.value).is_less(start)


func test_threat_steady_never_falls_but_still_climbs() -> void:
	var meter := ThreatMeter.new(RaidDef.new())
	meter.add(50.0)
	meter.steady = true
	for k: int in 200:
		meter.tick(0.2)
	assert_float(meter.value).is_equal(50.0)
	assert_bool(meter.is_falling()).is_false()
	meter.add(10.0)
	assert_float(meter.value).is_equal(60.0)
