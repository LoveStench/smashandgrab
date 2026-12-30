extends GdUnitTestSuite
## The horde's bar, what it is worth, and the pod's arrow (Draft 91).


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


func test_gauge_fire_runs_from_cool_to_hot() -> void:
	var hues: Array[float] = []
	for k: int in 3:
		hues.append(RaidPalette.RANKS[k].h)
	assert_float(hues[0]).is_greater(hues[1])
	assert_float(hues[1]).is_greater(hues[2])
	assert_float(RaidPalette.hue_distance(RaidPalette.RANKS[3], Color.RED)).is_less(12.0)


func test_gauge_rank_up_stamps_its_letter_then_rests() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.show_threat(_meter(29.0))
	assert_float(gauge.letter_size(1)).is_equal(float(UiStyle.SMALL))
	gauge.show_threat(_meter(31.0))
	assert_float(gauge.letter_size(1)).is_greater(ThreatGauge.LETTER_SIZES[1])
	gauge._process(ThreatGauge.POP_SECONDS)
	assert_float(gauge.letter_size(1)).is_equal(float(ThreatGauge.LETTER_SIZES[1]))


func test_gauge_passed_letters_go_small_in_their_colour() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.show_threat(_meter(70.0))
	assert_float(gauge.letter_size(1)).is_equal(float(UiStyle.SMALL))
	assert_bool(gauge.letter_colour(1) == RaidPalette.RANKS[1]).is_true()
	assert_bool(gauge.letter_colour(2) == RaidPalette.RANK_TEXT[2]).is_true()
	assert_bool(gauge.letter_colour(3) == UiStyle.MUTE).is_true()


func test_gauge_fire_flares_on_a_gain_then_settles() -> void:
	var gauge: ThreatGauge = _gauge()
	gauge.show_threat(_meter(40.0))
	assert_int(gauge.mood()).is_equal(HordeSkull.Mood.FLARE)
	gauge._process(ThreatGauge.KICK_SECONDS)
	assert_int(gauge.mood()).is_equal(HordeSkull.Mood.BURNING)


func test_gauge_fire_is_low_in_a_breath() -> void:
	var gauge: ThreatGauge = _gauge()
	var meter: ThreatMeter = _meter(70.0)
	meter.held = true
	gauge.show_threat(meter)
	assert_int(gauge.mood()).is_equal(HordeSkull.Mood.HELD)


func test_horde_skull_every_cell_is_on_the_sheet_and_loops() -> void:
	var sheet := Rect2(Vector2.ZERO, ThreatGauge.SKULL.get_size())
	for rank: int in ThreatMeter.RANKS.size():
		for mood: int in HordeSkull.Mood.size():
			for step: int in 40:
				assert_bool(sheet.encloses(HordeSkull.region(rank, mood, step * 0.31))).is_true()
	var turn: float = HordeSkull.FRAMES / HordeSkull.FPS[3]
	assert_bool(HordeSkull.region(3, 0, turn) == HordeSkull.region(3, 0, 0.0)).is_true()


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
		var label := Rect2(arrow.label_spot() - Vector2(32, 8), Vector2(64, 14)).grow(8.0)
		assert_bool(label.has_point(arrow.spot())).is_false()
