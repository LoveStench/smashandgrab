extends GdUnitTestSuite
## HulkOffer (Drafts 44-45): the event hulk and three small hulks worked out
## from the offer seed, the windows and the rerolls; the low and high
## difficulty guarantee across all four; a launch builds a new part.

const SWEEP := 400

var _content: LevelContent
var _def: OfferDef


func before() -> void:
	_content = GameData.level_content()
	_def = GameData.offer()


func _roll(seed_value: int, small: int = 10, rerolls: int = 0, event: int = 3) -> Array[HulkDef]:
	return HulkOffer.roll(_content, _def, seed_value, small, rerolls, event)


func _seeds(hulks: Array[HulkDef]) -> Array[int]:
	var out: Array[int] = []
	for hulk: HulkDef in hulks:
		out.append(hulk.level_seed)
	return out


func test_offer_window_counts_whole_periods() -> void:
	assert_array(
		[HulkOffer.window(0, 1800), HulkOffer.window(1799, 1800), HulkOffer.window(1800, 1800)]
	).is_equal([0, 0, 1])


func test_offer_window_with_zero_length_does_not_divide_by_zero() -> void:
	assert_int(HulkOffer.window(50, 0)).is_equal(50)


func test_offer_seconds_left_runs_to_the_window_end() -> void:
	assert_int(HulkOffer.seconds_left(1900, 1, 1800)).is_equal(1700)


func test_offer_seconds_left_past_the_end_is_zero() -> void:
	assert_int(HulkOffer.seconds_left(9000, 1, 1800)).is_equal(0)


func test_offer_has_the_event_hulk_then_three_small() -> void:
	var hulks: Array[HulkDef] = _roll(5)
	assert_int(hulks.size()).is_equal(4)
	assert_bool(hulks[0].is_event).is_true()
	for k: int in range(1, 4):
		assert_bool(hulks[k].is_event).is_false()


func test_offer_same_inputs_same_hulks() -> void:
	assert_array(_seeds(_roll(77))).is_equal(_seeds(_roll(77)))


func test_offer_reroll_changes_only_the_small_hulks() -> void:
	var before_roll: Array[HulkDef] = _roll(77, 10, 0)
	var after_roll: Array[HulkDef] = _roll(77, 10, 1)
	assert_int(after_roll[0].level_seed).is_equal(before_roll[0].level_seed)
	assert_array(_seeds(after_roll).slice(1)).is_not_equal(_seeds(before_roll).slice(1))


func test_offer_new_small_window_keeps_the_event_hulk() -> void:
	assert_int(_roll(77, 11)[0].level_seed).is_equal(_roll(77, 10)[0].level_seed)


func test_offer_new_event_window_changes_the_event_hulk() -> void:
	assert_int(_roll(77, 10, 0, 4)[0].level_seed).is_not_equal(_roll(77, 10, 0, 3)[0].level_seed)


func test_offer_event_hulk_has_every_biome_the_event_size_and_air() -> void:
	var event: HulkDef = _roll(9)[0]
	assert_array(Array(event.biomes)).contains_exactly_in_any_order(
		Array(_content.implemented_biomes())
	)
	assert_array([event.width_slots, event.height_slots]).is_equal([12, 8])
	assert_float(event.air_seconds).is_equal(360.0)


func test_offer_small_hulks_use_the_raid_air() -> void:
	assert_float(_roll(9)[1].air_seconds).is_equal(0.0)


func test_offer_sweep_always_holds_a_low_and_a_high_difficulty() -> void:
	var failed := PackedStringArray()
	for k: int in SWEEP:
		var ids: Array = _roll(k, k % 7, k % 3, k % 5).map(
			func(h: HulkDef) -> String:
				return h.difficulty.id,
		)
		var low: bool = ids.has("easy") or ids.has("medium")
		var high: bool = ids.has("extreme") or ids.has("good_luck")
		if not (low and high):
			failed.append("offer %d: %s" % [k, ids])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func test_offer_sweep_every_biome_offered_among_the_small_hulks() -> void:
	for k: int in 100:
		var small: Array[HulkDef] = _roll(k).slice(1)
		assert_array(Array(HulkSet.missing_biomes(_content, small))).is_empty()


func test_offer_guarantee_never_changes_the_event_hulk() -> void:
	var all: Array[DifficultyDef] = _content.difficulties
	var hard: DifficultyDef = all.filter(
		func(d: DifficultyDef) -> bool:
			return d.id == "hard",
	)[0]
	var hulks: Array[HulkDef] = _roll(3)
	for hulk: HulkDef in hulks:
		hulk.difficulty = hard
	HulkOffer.guarantee(hulks, all, _def, RandomNumberGenerator.new())
	assert_str(hulks[0].difficulty.id).is_equal("hard")
	var ids: Array = hulks.map(
		func(h: HulkDef) -> String:
			return h.difficulty.id,
	)
	assert_bool(ids.has("easy") or ids.has("medium")).is_true()
	assert_bool(ids.has("extreme") or ids.has("good_luck")).is_true()


func test_offer_guarantee_keeps_an_offer_that_already_holds_both() -> void:
	var hulks: Array[HulkDef] = _roll(3)
	var all: Array[DifficultyDef] = _content.difficulties
	hulks[1].difficulty = all.filter(
		func(d: DifficultyDef) -> bool:
			return d.id == "easy",
	)[0]
	hulks[2].difficulty = all.filter(
		func(d: DifficultyDef) -> bool:
			return d.id == "extreme",
	)[0]
	var before_ids: Array = hulks.map(
		func(h: HulkDef) -> String:
			return h.difficulty.id,
	)
	HulkOffer.guarantee(hulks, all, _def, RandomNumberGenerator.new())
	assert_array(
		hulks.map(
			func(h: HulkDef) -> String:
				return h.difficulty.id,
		)
	).is_equal(before_ids)


func test_hulk_for_launch_builds_a_new_part_with_the_same_conditions() -> void:
	var hulk: HulkDef = _roll(3)[0]
	var first: HulkDef = hulk.for_launch(0)
	var second: HulkDef = hulk.for_launch(1)
	assert_int(first.level_seed).is_not_equal(second.level_seed)
	assert_array([first.name, first.width_slots, first.is_event, first.air_seconds]).is_equal(
		[hulk.name, hulk.width_slots, true, hulk.air_seconds]
	)
	assert_object(first.difficulty).is_same(hulk.difficulty)


func test_hulk_for_launch_same_launch_same_seed() -> void:
	var hulk: HulkDef = _roll(3)[1]
	assert_int(hulk.for_launch(4).level_seed).is_equal(hulk.for_launch(4).level_seed)
	assert_int(hulk.for_launch(4).level_seed).is_greater(0)


func test_offer_def_lint_reports_unknown_difficulty() -> void:
	var problems: PackedStringArray = OfferDef.cross_check(
		{ "low_difficulties": ["easy", "chill"] },
		PackedStringArray(["easy"]),
	)
	assert_str("\n".join(problems)).contains("low_difficulties 'chill' is not a difficulty")
