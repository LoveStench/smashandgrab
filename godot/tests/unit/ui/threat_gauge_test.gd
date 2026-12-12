extends GdUnitTestSuite
## The slot-machine threat meter and the rank badge (Draft 40).


func _gauge() -> ThreatGauge:
	return auto_free(ThreatGauge.new())


func _meter(value: float) -> ThreatMeter:
	var meter := ThreatMeter.new(RaidDef.new())
	meter.add(value)
	return meter


func test_gauge_fill_takes_the_rank_colour() -> void:
	var gauge: ThreatGauge = _gauge()
	for k: int in 4:
		gauge.show_threat(_meter([10.0, 40.0, 70.0, 90.0][k]))
		assert_bool(gauge.fill_colour() == RaidPalette.RANKS[k]).is_true()


func test_gauge_rank_up_throws_sparks() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.show_threat(_meter(29.0))
	assert_int(gauge.spark_count()).is_equal(0)
	gauge.show_threat(_meter(31.0))
	assert_int(gauge.spark_count()).is_equal(ThreatGauge.BURST_SPARKS)


func test_gauge_sparks_never_pass_their_cap() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.show_threat(_meter(100.0))
	for k: int in 600:
		gauge._process(0.05)
		assert_int(gauge.spark_count()).is_less_equal(ThreatGauge.MAX_SPARKS)


func test_gauge_locked_stops_throwing_sparks() -> void:
	var gauge: ThreatGauge = _gauge()
	var meter: ThreatMeter = _meter(100.0)
	meter.lock()
	gauge.show_threat(meter)
	for k: int in 60:
		gauge._process(0.05)
	assert_bool(gauge.locked).is_true()
	assert_int(gauge.spark_count()).is_equal(0)


func test_rank_badge_names_rank_amount_and_lock() -> void:
	var badge: RankBadge = auto_free(RankBadge.new())
	var meter: ThreatMeter = _meter(40.0)
	badge.show_rank(meter)
	assert_str(badge.text()).is_equal("B x1.5")
	meter.add(50.0)
	meter.lock()
	badge.show_rank(meter)
	assert_str(badge.text()).is_equal("S x3 LOCKED")


func test_pod_arrow_hides_while_the_pod_is_on_screen() -> void:
	var arrow: PodArrow = auto_free(PodArrow.new())
	arrow.point(Vector2(200, 100), false)
	assert_bool(arrow.visible).is_false()
	arrow.point(Vector2(1600, 0), false)
	assert_bool(arrow.visible).is_true()
	assert_int(arrow.metres()).is_equal(50)


func test_pod_arrow_stays_inside_its_frame() -> void:
	var arrow: PodArrow = auto_free(PodArrow.new())
	for turn: int in 16:
		arrow.point(Vector2.from_angle(TAU * turn / 16.0) * 5000.0, false)
		assert_bool(PodArrow.FRAME.grow(1.0).has_point(arrow.spot())).is_true()


## Bug (Draft 40 screenshots): pointing right, the arrow covered its label.
func test_pod_arrow_never_covers_its_label() -> void:
	var arrow: PodArrow = auto_free(PodArrow.new())
	for turn: int in 32:
		arrow.point(Vector2.from_angle(TAU * turn / 32.0) * 5000.0, false)
		var label := Rect2(arrow.label_spot() - Vector2(32, 8), Vector2(64, 14))
		assert_bool(label.has_point(arrow.spot())).is_false()
