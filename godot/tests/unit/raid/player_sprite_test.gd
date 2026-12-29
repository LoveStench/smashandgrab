extends GdUnitTestSuite


func test_frame_at_standing_is_the_first_frame() -> void:
	assert_int(PlayerSprite.frame_at(false, false, 3.0)).is_equal(PlayerSprite.STAND)


func test_frame_at_running_loops_the_run() -> void:
	var seen: Dictionary = { }
	for k: int in 40:
		seen[PlayerSprite.frame_at(true, false, k * 0.05)] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([1, 2, 3, 4])


func test_frame_at_boosters_burn_only_in_a_dash() -> void:
	for k: int in 40:
		assert_int(PlayerSprite.frame_at(true, true, k * 0.05)).is_greater_equal(
			PlayerSprite.DASH_FROM
		)
		assert_int(PlayerSprite.frame_at(true, false, k * 0.05)).is_less(PlayerSprite.DASH_FROM)


func test_sheet_has_every_frame() -> void:
	var sheet: Texture2D = load("res://assets/art/raid/player.png")
	var frames: int = PlayerSprite.DASH_FROM + PlayerSprite.DASH_FRAMES
	assert_int(sheet.get_width()).is_equal(sheet.get_height() * frames)
