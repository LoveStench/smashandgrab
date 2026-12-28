extends GdUnitTestSuite
## Where the warning before a wave points from (Draft 66).


func test_wave_arrows_spot_is_on_the_frame() -> void:
	for offset: Vector2 in [Vector2(900, 0), Vector2(0, -900), Vector2(-700, 650), Vector2(3, 5)]:
		assert_bool(WaveArrows.FRAME.grow(1.0).has_point(WaveArrows.spot(offset))).is_true()


func test_wave_arrows_from_above_stay_clear_of_a_burst() -> void:
	var burst: Rect2 = RaidCallouts.BURST
	var above := Vector2(20, -900)
	assert_bool(burst.has_point(WaveArrows.spot(above))).is_true()
	assert_float(WaveArrows.spot_clear_of(above, burst).y).is_greater(burst.end.y + 8.0)


func test_wave_arrows_elsewhere_do_not_move_for_a_burst() -> void:
	for offset: Vector2 in [Vector2(900, 0), Vector2(0, 900), Vector2(-900, -100)]:
		assert_vector(WaveArrows.spot_clear_of(offset, RaidCallouts.BURST)).is_equal(
			WaveArrows.spot(offset),
		)


func test_wave_arrows_no_burst_no_change() -> void:
	var above := Vector2(20, -900)
	assert_vector(WaveArrows.spot_clear_of(above, Rect2())).is_equal(WaveArrows.spot(above))
