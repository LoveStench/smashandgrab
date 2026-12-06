extends GdUnitTestSuite

const SOURCE := Vector2i(960, 540)
const EPS := 0.0001


func test_scale_for_1080p_is_exact_2x() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(1920, 1080), SOURCE)).is_equal(2.0)


func test_scale_for_4k_is_exact_4x() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(3840, 2160), SOURCE)).is_equal(4.0)


func test_scale_for_1440p_is_fractional_two_and_two_thirds() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(2560, 1440), SOURCE)).is_equal_approx(8.0 / 3.0, EPS)


func test_scale_for_native_size_is_1x() -> void:
	assert_float(ScreenFit.scale_for(SOURCE, SOURCE)).is_equal(1.0)


func test_scale_for_ultrawide_is_limited_by_height() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(3440, 1440), SOURCE)).is_equal_approx(8.0 / 3.0, EPS)


func test_scale_for_tall_window_is_limited_by_width() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(1920, 3000), SOURCE)).is_equal(2.0)


func test_scale_for_just_above_whole_number_snaps_down() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(1925, 1084), SOURCE)).is_equal(2.0)


func test_scale_for_just_below_whole_number_does_not_snap_up() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(1915, 1077), SOURCE)).is_less(2.0)


func test_scale_for_smaller_than_source_shrinks_below_1x() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(480, 270), SOURCE)).is_equal(0.5)


func test_scale_for_zero_window_is_zero() -> void:
	assert_float(ScreenFit.scale_for(Vector2i.ZERO, SOURCE)).is_equal(0.0)


func test_scale_for_negative_window_is_zero() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(-1920, 1080), SOURCE)).is_equal(0.0)


func test_scale_for_zero_source_is_zero() -> void:
	assert_float(ScreenFit.scale_for(Vector2i(1920, 1080), Vector2i.ZERO)).is_equal(0.0)


func test_fit_rect_4k_fills_window() -> void:
	var rect: Rect2 = ScreenFit.fit_rect(Vector2i(3840, 2160), SOURCE)
	assert_vector(rect.position).is_equal(Vector2.ZERO)
	assert_vector(rect.size).is_equal(Vector2(3840, 2160))


func test_fit_rect_ultrawide_is_centred_with_side_bars() -> void:
	var rect: Rect2 = ScreenFit.fit_rect(Vector2i(3440, 1440), SOURCE)
	assert_vector(rect.position).is_equal(Vector2(440, 0))


func test_fit_rect_odd_margin_lands_on_whole_pixel() -> void:
	var rect: Rect2 = ScreenFit.fit_rect(Vector2i(1921, 1080), SOURCE)
	assert_vector(rect.position).is_equal(Vector2(0, 0))


func test_fit_rect_zero_window_is_empty_at_origin() -> void:
	var rect: Rect2 = ScreenFit.fit_rect(Vector2i.ZERO, SOURCE)
	assert_vector(rect.position).is_equal(Vector2.ZERO)
	assert_vector(rect.size).is_equal(Vector2.ZERO)
