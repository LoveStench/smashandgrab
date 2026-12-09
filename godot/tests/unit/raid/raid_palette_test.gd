extends GdUnitTestSuite
## Reserved colours must stay apart on the hue wheel (art bible §2).

const MIN_HUE_GAP := 30.0
const MIN_VALUE_GAP := 0.2


func test_palette_blood_is_clear_of_player_fire() -> void:
	assert_float(RaidPalette.hue_distance(RaidPalette.BLOOD_CORE, RaidPalette.PLAYER_FIRE)).is_greater_equal(
		MIN_HUE_GAP
	)


func test_palette_blood_is_clear_of_enemy_fire() -> void:
	assert_float(RaidPalette.hue_distance(RaidPalette.BLOOD_CORE, RaidPalette.ENEMY_FIRE)).is_greater_equal(
		MIN_HUE_GAP
	)


## Blood went back to red (owner call, Stage 2b), sharing the vignette's hue:
## it must stay clearly darker, and its border darker still.
func test_palette_blood_is_darker_than_vignette() -> void:
	assert_float(RaidPalette.VIGNETTE.v - RaidPalette.BLOOD_CORE.v).is_greater_equal(MIN_VALUE_GAP)
	for stain: Color in RaidPalette.BLOOD_STAINS:
		assert_float(RaidPalette.VIGNETTE.v - stain.v).is_greater_equal(MIN_VALUE_GAP)


func test_palette_blood_border_is_darker_than_blood() -> void:
	assert_float(RaidPalette.BLOOD_CORE.v - RaidPalette.BLOOD_RIM.v).is_greater_equal(MIN_VALUE_GAP)


func test_palette_enemy_fire_is_clear_of_player_fire_and_vignette() -> void:
	for other: Color in [
		RaidPalette.PLAYER_FIRE,
		RaidPalette.PLAYER_FIRE_REVOLVER,
		RaidPalette.VIGNETTE,
	]:
		assert_float(RaidPalette.hue_distance(RaidPalette.ENEMY_FIRE, other)).is_greater_equal(
			MIN_HUE_GAP
		)


func test_palette_hue_distance_wraps_round_the_wheel() -> void:
	assert_float(RaidPalette.hue_distance(Color.from_hsv(0.95, 1, 1), Color.from_hsv(0.05, 1, 1))).is_equal_approx(
		36.0,
		0.01,
	)
