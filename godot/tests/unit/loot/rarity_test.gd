extends GdUnitTestSuite

const RESERVED: Array[Color] = [
	RaidPalette.PLAYER_FIRE,
	RaidPalette.PLAYER_FIRE_REVOLVER,
	RaidPalette.ENEMY_FIRE,
	RaidPalette.BLOOD_CORE,
	RaidPalette.VIGNETTE,
	RaidPalette.THREAT_WARNING,
	RaidPalette.OXYGEN,
	RaidPalette.BULKHEAD,
]


func test_rarity_colours_keep_clear_of_reserved_palette() -> void:
	for tier: int in Rarity.PRISMATIC:
		var c: Color = Rarity.COLORS[tier]
		if c.s < Rarity.GREY_SATURATION:
			continue
		for reserved: Color in RESERVED:
			assert_float(RaidPalette.hue_distance(c, reserved)) \
					.override_failure_message("%s is too close to %s"
			% [Rarity.NAMES[tier], reserved.to_html()]) \
					.is_greater_equal(Rarity.MIN_HUE_GAP)


func test_rarity_gold_would_fail_the_gap() -> void:
	assert_float(RaidPalette.hue_distance(Color("ffd23f"), RaidPalette.PLAYER_FIRE)).is_less(
		Rarity.MIN_HUE_GAP
	)


func test_rarity_index_known_and_unknown() -> void:
	assert_int(Rarity.index("rare")).is_equal(Rarity.RARE)
	assert_int(Rarity.index("legendary")).is_equal(-1)


func test_rarity_beam_from_rare_up() -> void:
	assert_bool(Rarity.has_beam(Rarity.UNCOMMON)).is_false()
	assert_bool(Rarity.has_beam(Rarity.RARE)).is_true()
	assert_bool(Rarity.has_beam(Rarity.PRISMATIC)).is_true()


func test_rarity_prismatic_colour_shifts_over_time() -> void:
	assert_bool(
		Rarity.color(Rarity.PRISMATIC, 0.0).is_equal_approx(Rarity.color(Rarity.PRISMATIC, 1.0))
	).is_false()


func test_rarity_colour_out_of_range_is_clamped() -> void:
	assert_bool(Rarity.color(99) == Rarity.COLORS[Rarity.PRISMATIC]).is_true()
