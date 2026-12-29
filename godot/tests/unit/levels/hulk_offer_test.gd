extends GdUnitTestSuite
## HulkOffer (Drafts 44-45 and 59): the event hulk and three small hulks worked
## out from the offer seed, the windows and the rituals done; the ritual level
## sets what they can be; a launch builds a new part. (Draft 59 cut the paid
## reroll and the "one low and one high difficulty" guarantee.)

const SWEEP := 400

var _content: LevelContent
var _def: OfferDef
var _rites: RitualDef


func before() -> void:
	_content = GameData.level_content()
	_def = GameData.offer()
	_rites = GameData.rituals()


func _profile(seed_value: int, small: int = 10, event: int = 3, level: int = 0) -> Profile:
	var profile := Profile.new()
	profile.offer_seed = seed_value
	profile.offer_window = small
	profile.event_window = event
	profile.ritual_level = level
	profile.event_level = level
	return profile


func _roll(seed_value: int, small: int = 10, event: int = 3, level: int = 0) -> Array[HulkDef]:
	return HulkOffer.roll(_content, _def, _rites, _profile(seed_value, small, event, level))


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


func test_offer_new_small_window_keeps_the_event_hulk() -> void:
	assert_int(_roll(77, 11)[0].level_seed).is_equal(_roll(77, 10)[0].level_seed)


func test_offer_new_event_window_changes_the_event_hulk() -> void:
	assert_int(_roll(77, 10, 4)[0].level_seed).is_not_equal(_roll(77, 10, 3)[0].level_seed)


func test_offer_event_hulk_has_every_biome_the_event_size_and_air() -> void:
	var event: HulkDef = _roll(9)[0]
	assert_array(Array(event.biomes)).contains_exactly_in_any_order(
		Array(_content.implemented_biomes())
	)
	assert_array([event.width_slots, event.height_slots]).is_equal([12, 8])
	assert_float(event.air_seconds).is_equal(360.0)


func test_offer_small_hulks_use_the_raid_air() -> void:
	assert_float(_roll(9)[1].air_seconds).is_equal(0.0)


func test_offer_sweep_every_biome_offered_among_the_small_hulks() -> void:
	for k: int in 100:
		var small: Array[HulkDef] = _roll(k).slice(1)
		assert_array(Array(HulkSet.missing_biomes(_content, small))).is_empty()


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


func test_offer_summoned_hulk_takes_its_place_and_nothing_else_moves() -> void:
	var plain: Array[HulkDef] = _roll(77)
	var profile: Profile = _profile(77)
	profile.summons[1] = HulkSummon.make(
		99,
		"hard",
		PackedStringArray(["flesh", "science"]),
		HulkSummon.MINOR,
	)
	var hulks: Array[HulkDef] = HulkOffer.roll(_content, _def, _rites, profile)
	assert_str(hulks[2].difficulty.id).is_equal("hard")
	assert_array(Array(hulks[2].biomes)).is_equal(["flesh", "science"])
	assert_str(hulks[2].called_by).is_equal(HulkSummon.MINOR)
	assert_str(hulks[2].for_launch(1).called_by).is_equal(HulkSummon.MINOR)
	for k: int in [0, 1, 3]:
		assert_int(hulks[k].level_seed).is_equal(plain[k].level_seed)


## Easy goes at level 2 and Medium at level 4 (owner: Hard is the final floor),
## but for the extra hulk for gearing up, which is always easier (Draft 87).
func test_offer_sweep_small_hulks_stay_inside_the_level_s_odds() -> void:
	for level: int in _rites.levels.size():
		var allowed: Dictionary = _rites.odds_at(level)
		var seen: Dictionary[String, bool] = { }
		for k: int in SWEEP:
			for hulk: HulkDef in _roll(k, 10, 3, level).slice(1):
				if not hulk.for_gear:
					seen[hulk.difficulty.id] = true
		assert_array(seen.keys()).contains_exactly_in_any_order(allowed.keys())


func test_offer_sweep_event_hulk_is_one_of_the_two_hardest() -> void:
	for level: int in _rites.levels.size():
		var allowed: Array = _rites.odds_at(level).keys().slice(-2)
		for k: int in 60:
			assert_array(allowed).contains([_roll(k, 10, 3, level)[0].difficulty.id])


func test_offer_ritual_mid_window_leaves_the_event_hulk_s_difficulty() -> void:
	for k: int in 40:
		var profile: Profile = _profile(k)
		var was: HulkDef = HulkOffer.roll(_content, _def, _rites, profile)[0]
		profile.ritual_level = 4
		var now: HulkDef = HulkOffer.roll(_content, _def, _rites, profile)[0]
		assert_str(now.difficulty.id).is_equal(was.difficulty.id)


func test_offer_gear_hulk_comes_with_the_third_major_ritual() -> void:
	assert_int(_roll(5, 10, 3, 2).size()).is_equal(4)
	var hulks: Array[HulkDef] = _roll(5, 10, 3, 3)
	assert_int(hulks.size()).is_equal(5)
	assert_bool(hulks[4].for_gear).is_true()
	for k: int in 4:
		assert_bool(hulks[k].for_gear).is_false()


func test_offer_gear_hulk_leaves_the_others_alone() -> void:
	var with: Array[int] = _seeds(_roll(5, 10, 3, 3))
	var def := OfferDef.from_dict(GameData.load_checked("offer.json", OfferDef.SCHEMA))
	def.gear_from_level = 99
	var without: Array[HulkDef] = HulkOffer.roll(_content, def, _rites, _profile(5, 10, 3, 3))
	assert_array(with.slice(0, 4)).is_equal(_seeds(without))


func test_offer_sweep_gear_hulk_is_medium_or_easier_with_its_own_name() -> void:
	for k: int in 60:
		var hulks: Array[HulkDef] = _roll(k, k, 3, 8)
		var extra: HulkDef = hulks[4]
		assert_array(["easy", "medium"]).contains([extra.difficulty.id])
		for other: int in 4:
			assert_str(hulks[other].name).is_not_equal(extra.name)


func test_hulk_def_for_gear_holds_no_quest_on_any_launch() -> void:
	var extra: HulkDef = _roll(5, 10, 3, 4)[4]
	var launched: HulkDef = extra.for_launch(3)
	assert_bool(launched.for_gear).is_true()
	assert_bool(launched.has_biome(extra.biomes[0])).is_true()
	assert_bool(launched.holds_quest(extra.biomes[0])).is_false()


func test_offer_gear_hulk_level_has_no_quest_room() -> void:
	var extra: HulkDef = _roll(5, 10, 3, 4)[4]
	extra.biomes = _content.implemented_biomes()
	var level: GeneratedLevel = LevelGenerator.generate(_content, extra.for_launch(1))
	assert_int(level.quest_rooms.size()).is_equal(0)


func test_offer_def_cross_check_wants_known_difficulties() -> void:
	var names := PackedStringArray(["easy"])
	assert_int(OfferDef.cross_check({ "gear_odds": { "easy": 1 } }, names).size()).is_equal(0)
	assert_int(OfferDef.cross_check({ "gear_odds": { "ghost": 1 } }, names).size()).is_equal(1)
	assert_int(OfferDef.cross_check({ "gear_odds": { } }, names).size()).is_equal(1)
