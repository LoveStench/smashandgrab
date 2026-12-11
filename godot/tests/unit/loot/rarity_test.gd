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


func test_rarity_quest_colour_is_its_own_gold() -> void:
	assert_bool(Rarity.color(Rarity.QUEST) == Rarity.QUEST_COLOR).is_true()
	assert_str(Rarity.QUEST_COLOR.to_html(false)).is_equal("ffd23f")


func test_rarity_quest_is_never_a_rollable_rarity() -> void:
	assert_int(Rarity.index("quest")).is_equal(-1)
	assert_int(Rarity.NAMES.size()).is_equal(Rarity.QUEST)


func test_rarity_quest_colour_stands_apart_from_every_rarity() -> void:
	for tier: int in Rarity.PRISMATIC:
		var c: Color = Rarity.COLORS[tier]
		if c.s < Rarity.GREY_SATURATION:
			continue
		var gap: float = absf(c.h - Rarity.QUEST_COLOR.h) * 360.0
		assert_float(minf(gap, 360.0 - gap)).is_greater_equal(Rarity.MIN_HUE_GAP)


func test_rarity_quest_has_the_tallest_beam_tier() -> void:
	assert_bool(Rarity.has_beam(Rarity.QUEST)).is_true()
	assert_int(Rarity.QUEST).is_greater(Rarity.PRISMATIC)


func test_rarity_story_quest_item_takes_the_quest_tier() -> void:
	var def := ItemDef.from_dict({ "id": "q", "kind": "quest_story", "rarity": "epic" })
	assert_int(def.tier).is_equal(Rarity.QUEST)


func test_rarity_other_items_keep_their_rarity_tier() -> void:
	var def := ItemDef.from_dict({ "id": "c", "kind": "component", "rarity": "epic" })
	assert_int(def.tier).is_equal(Rarity.EPIC)
