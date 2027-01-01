extends GdUnitTestSuite
## Minor and Major rituals and the Deepening (Draft 59), over the game's data.

var _def: RitualDef = GameData.rituals()
var _catalog: ItemCatalog = GameData.catalog()
var _content: LevelContent = GameData.level_content()


func _profile(items: Dictionary = { }, level: int = 0) -> Profile:
	var profile: Profile = TestProgress.profile()
	# TestProgress reads the whole catalog to add items: too slow for sweeps.
	for id: String in items:
		ProfileDebug.add_item(profile, id, int(items[id]), _catalog)
	profile.ritual_level = level
	return profile


func _minor(profile: Profile, payment: Dictionary, index: int = 0, lean: int = 0) -> bool:
	return RitualRules.minor(
		profile,
		_def,
		_catalog,
		_content.implemented_biomes(),
		index,
		lean,
		payment,
		_def.minor_cost,
	)


func _major(profile: Profile, payment: Dictionary) -> bool:
	return RitualRules.major(profile, _def, _catalog, _content.implemented_biomes(), payment)


func test_tilted_nastier_at_level_four_matches_the_design() -> void:
	var odds: Dictionary = RitualRules.tilted(_def.odds_at(4), RitualRules.NASTIER, 2.0)
	assert_dict(RitualRules.percents(odds)).is_equal({ "hard": 27, "extreme": 34, "good_luck": 39 })


func test_tilted_never_adds_or_drops_a_difficulty() -> void:
	for level: int in _def.levels.size():
		for lean: int in [RitualRules.CALMER, RitualRules.ANY, RitualRules.NASTIER]:
			var odds: Dictionary = RitualRules.tilted(_def.odds_at(level), lean, _def.minor_tilt)
			assert_array(odds.keys()).is_equal(_def.odds_at(level).keys())


func test_percents_always_add_up_to_a_hundred() -> void:
	for level: int in _def.levels.size():
		for lean: int in [-1, 0, 1]:
			var total: int = 0
			var odds: Dictionary = RitualRules.tilted(_def.odds_at(level), lean, 2.0)
			for share: int in RitualRules.percents(odds).values():
				total += share
			assert_int(total).is_equal(100)


func test_minor_takes_the_parts_and_calls_one_hulk() -> void:
	var profile: Profile = _profile({ "rust_finger": 6 })
	assert_bool(_minor(profile, { "rust_finger": 4 }, 2)).is_true()
	assert_int(profile.stash.count_of("rust_finger")).is_equal(2)
	assert_object(profile.summons[2]).is_not_null()
	assert_object(profile.summons[0]).is_null()
	assert_int(profile.ritual_level).is_equal(0)


func test_minor_refused_changes_nothing() -> void:
	var profile: Profile = _profile({ "rust_finger": 3, "black_heart": 9 })
	assert_bool(_minor(profile, { "rust_finger": 4 })).is_false()
	assert_bool(_minor(profile, { "rust_finger": 3 })).is_false()
	assert_bool(_minor(profile, { "black_heart": 4 })).is_false()
	assert_bool(_minor(profile, { "rust_finger": 3, "black_heart": 1 })).is_false()
	assert_bool(_minor(profile, { "rust_finger": 4 }, 3)).is_false()
	assert_int(profile.stash.count_of("rust_finger")).is_equal(3)
	assert_int(profile.rituals_done).is_equal(0)


## Owner: a Minor never reaches past what the ritual level offers.
func test_minor_sweep_stays_inside_the_level_s_band() -> void:
	for level: int in _def.levels.size():
		for k: int in 60:
			var profile: Profile = _profile({ "meat_tongue": 4 }, level)
			profile.offer_seed = k
			assert_bool(_minor(profile, { "meat_tongue": 4 }, 0, RitualRules.NASTIER)).is_true()
			assert_bool(_def.odds_at(level).has(profile.summons[0].difficulty)).is_true()


func test_minor_parts_pull_the_hulk_towards_their_biome() -> void:
	var flesh: Dictionary = { "meat_tongue": 0, "rust_finger": 0 }
	for id: String in flesh:
		for k: int in 200:
			var profile: Profile = _profile({ id: 4 })
			profile.offer_seed = k
			_minor(profile, { id: 4 })
			flesh[id] += 1 if profile.summons[0].biomes.has("flesh") else 0
	assert_int(flesh["meat_tongue"]).is_greater(flesh["rust_finger"])
	assert_int(flesh["meat_tongue"]).is_greater(180)


func test_minor_twice_calls_a_different_hulk_each_time() -> void:
	var profile: Profile = _profile({ "rust_finger": 8 })
	_minor(profile, { "rust_finger": 4 })
	var first: int = profile.summons[0].seed_value
	_minor(profile, { "rust_finger": 4 })
	assert_int(profile.summons[0].seed_value).is_not_equal(first)


func test_major_raises_the_level_and_guarantees_a_hulk() -> void:
	var sure: Array[String] = ["", "hard", "extreme", "good_luck", "good_luck"]
	var pay: Array[String] = ["", "rust_knuckle", "rust_hand", "rust_saint", "rust_king"]
	for level: int in range(1, 5):
		var profile: Profile = _profile({ pay[level]: 3 }, level - 1)
		assert_bool(_major(profile, { pay[level]: 3 })).is_true()
		assert_int(profile.ritual_level).is_equal(level)
		var called: Array = profile.summons.map(
			func(summon: HulkSummon) -> String:
				return summon.difficulty,
		)
		assert_array(called).contains([sure[level]])
		assert_int(profile.stash.count_of(pay[level])).is_equal(0)


func test_major_takes_a_mix_of_kinds_but_only_its_own_rarity() -> void:
	var mix: Dictionary = { "rust_knuckle": 1, "glass_twins": 1, "meat_jaw": 1 }
	assert_bool(_major(_profile(mix), mix)).is_true()
	assert_bool(_major(_profile({ "rust_hand": 3 }), { "rust_hand": 3 })).is_false()
	assert_bool(_major(_profile({ "rust_knuckle": 2 }), { "rust_knuckle": 2 })).is_false()


func test_major_resets_the_luck_with_parts() -> void:
	var profile: Profile = _profile({ "rust_knuckle": 3 })
	profile.part_misses = 9
	_major(profile, { "rust_knuckle": 3 })
	assert_int(profile.part_misses).is_equal(0)


func test_deepening_takes_hearts_and_gives_its_item_and_blueprint() -> void:
	var profile: Profile = _profile({ "black_heart": 3, "rust_king": 3 }, 4)
	assert_bool(_major(profile, { "rust_king": 3 })).is_false()
	assert_bool(_major(profile, { "black_heart": 3 })).is_true()
	assert_int(profile.ritual_level).is_equal(5)
	assert_int(profile.stash.count_of("quiet_heart")).is_equal(1)
	assert_bool(BenchRules.learned_ids(profile).has("quiet_heart_blueprint")).is_true()


func test_deepening_past_the_last_is_refused() -> void:
	var profile: Profile = _profile({ "black_heart": 50 }, _def.max_level())
	assert_bool(_major(profile, { "black_heart": 5 })).is_false()
	assert_int(profile.stash.count_of("black_heart")).is_equal(50)


func test_deepened_stacks_changes_and_leaves_hard_and_the_data_alone() -> void:
	var hard: DifficultyDef = DifficultyDef.find(_content.difficulties, "hard")
	var worst: DifficultyDef = DifficultyDef.find(_content.difficulties, "good_luck")
	assert_object(RitualRules.deepened(_def, hard, 10)).is_same(hard)
	assert_object(RitualRules.deepened(_def, worst, 4)).is_same(worst)
	var deep: DifficultyDef = RitualRules.deepened(_def, worst, 10)
	assert_array([deep.pack_leaders, deep.nest_pack, deep.elite_brutes]).is_equal([2, 6, true])
	assert_float(deep.hunt_rest).is_equal_approx(0.5, 0.001)
	assert_float(deep.toughness).is_equal_approx(1.15, 0.001)
	assert_float(deep.loot_amount).is_equal_approx(1.6, 0.001)
	assert_float(deep.spawn_scale).is_equal(worst.spawn_scale)
	assert_float(worst.toughness).is_equal(1.0)


func test_first_deepening_puts_elites_on_extreme() -> void:
	var extreme: DifficultyDef = DifficultyDef.find(_content.difficulties, "extreme")
	assert_float(extreme.elite_share).is_equal(0.0)
	assert_float(RitualRules.deepened(_def, extreme, 5).elite_share).is_greater(0.0)


func test_rituals_open_with_umbra_s_quests() -> void:
	var progression: ProgressionContent = GameData.progression()
	var line: Array[SideQuestDef] = progression.line_of(RitualDef.KEEPER)
	assert_int(line.size()).is_equal(5)
	var profile: Profile = _profile()
	assert_bool(RitualRules.can_do_minor(profile, _def, progression)).is_false()
	profile.quests[line[0].id] = QuestRules.DONE
	assert_bool(RitualRules.can_do_minor(profile, _def, progression)).is_true()
	assert_bool(RitualRules.can_do_major(profile, _def, progression)).is_false()
	for k: int in 3:
		profile.quests[line[k].id] = QuestRules.DONE
	assert_bool(RitualRules.can_do_major(profile, _def, progression)).is_true()
	profile.ritual_level = 4
	assert_bool(RitualRules.can_do_major(profile, _def, progression)).is_false()
	for k: int in 5:
		profile.quests[line[k].id] = QuestRules.DONE
	assert_bool(RitualRules.can_do_major(profile, _def, progression)).is_true()


func test_note_extraction_counts_misses_until_the_needed_part_comes_home() -> void:
	var profile: Profile = _profile()
	var common: Array[PodSlot] = [PodSlot.make(1, "rust_finger", 5)]
	RitualRules.note_extraction(profile, _def, common, _catalog)
	RitualRules.note_extraction(profile, _def, [], _catalog)
	assert_int(profile.part_misses).is_equal(2)
	var needed: Array[PodSlot] = [PodSlot.make(2, "glass_twins", 1)]
	RitualRules.note_extraction(profile, _def, needed, _catalog)
	assert_int(profile.part_misses).is_equal(0)


func test_note_extraction_past_the_last_deepening_still_counts_hearts() -> void:
	var profile: Profile = _profile({ }, _def.max_level())
	RitualRules.note_extraction(profile, _def, [], _catalog)
	assert_int(profile.part_misses).is_equal(1)
	RitualRules.note_extraction(profile, _def, [PodSlot.make(1, "black_heart", 1)], _catalog)
	assert_int(profile.part_misses).is_equal(0)


func _hunt(profile: Profile, payment: Dictionary, index: int = 1) -> bool:
	var biomes: PackedStringArray = _content.implemented_biomes()
	return RitualRules.hunt(profile, _def, _catalog, biomes, index, payment)


func test_hunt_calls_one_hard_hulk_with_the_scorpion_for_hearts() -> void:
	for k: int in 20:
		var profile: Profile = _profile({ "black_heart": 3 }, _def.last_major())
		profile.offer_seed = k
		assert_bool(_hunt(profile, { "black_heart": 2 })).is_true()
		assert_int(profile.stash.count_of("black_heart")).is_equal(1)
		assert_str(profile.summons[1].by).is_equal(HulkSummon.HUNTED)
		assert_array(["extreme", "good_luck"]).contains([profile.summons[1].difficulty])
		assert_object(profile.summons[0]).is_null()


func test_hunt_refuses_before_hearts_the_wrong_price_and_an_empty_stash() -> void:
	var early: Profile = _profile({ "black_heart": 9 }, _def.last_major() - 1)
	assert_bool(_hunt(early, { "black_heart": 2 })).is_false()
	var profile: Profile = _profile({ "black_heart": 1, "rust_king": 2 }, _def.last_major())
	assert_bool(_hunt(profile, { "black_heart": 1 })).is_false()
	assert_bool(_hunt(profile, { "rust_king": 2 })).is_false()
	assert_bool(_hunt(profile, { "black_heart": 2 })).is_false()
	assert_int(profile.stash.count_of("black_heart")).is_equal(1)


func test_ritual_lint_reports_bad_levels_and_changes() -> void:
	var data: Dictionary = {
		"levels": [
			{ "odds": { "hard": 1, "easy": 1 } },
			{ "odds": { "easy": 1, "hard": 1 }, "guarantee": "extreme", "cost": 3 },
		],
		"deepenings": [
			{
				"name": "X",
				"cost": 3,
				"text": "x",
				"reward": "x",
				"changes": { "hard": { "toughness": 99, "mood": 1 }, "odd": { } },
			},
		],
		"strains": { "rust": "moon" },
	}
	var problems: String = "\n".join(
		RitualDef.cross_check(
			data,
			PackedStringArray(["easy", "hard", "extreme"]),
			PackedStringArray(["flesh"]),
		)
	)
	assert_str(problems).contains("odds must go from the easiest up")
	assert_str(problems).contains("guarantees a difficulty it does not offer")
	assert_str(problems).contains("needs 'rarity'")
	assert_str(problems).contains("toughness")
	assert_str(problems).contains("'mood' is not a difficulty field")
	assert_str(problems).contains("'odd' is not a difficulty")
	assert_str(problems).contains("unknown biome")


func test_ritual_items_are_in_no_loot_table() -> void:
	for id: String in _catalog.tables:
		for entry: String in _catalog.table(id).entry_items:
			var item: ItemDef = _catalog.item(entry)
			if item != null:
				assert_bool(item.ritual_only or item.kind == "monster_part").is_false()


## Draft 60: a Major gives the shops new stock at once, a Minor does not.
func test_major_clears_the_shop_stock_and_a_minor_keeps_it() -> void:
	var profile: Profile = _profile({ "rust_knuckle": 3, "rust_finger": 4 })
	profile.shop_lots = { "mabel_brasswell": ["rifle", "", "rpg"] }
	assert_bool(_minor(profile, { "rust_finger": 4 })).is_true()
	assert_dict(profile.shop_lots).is_not_empty()
	_major(profile, { "rust_knuckle": 3 })
	assert_dict(profile.shop_lots).is_empty()


func _called(by: String) -> Profile:
	var profile: Profile = TestProgress.profile()
	for k: int in HulkSet.COUNT:
		profile.summons[k] = HulkSummon.make(k + 1, "extreme", PackedStringArray(["flesh"]), by)
	return profile


func test_spend_hunt_uses_up_only_the_hulk_you_launched_at() -> void:
	var content: LevelContent = GameData.level_content()
	var profile: Profile = _called(HulkSummon.HUNTED)
	var at: int = HulkSet.summoned(content, profile.summons[1]).level_seed
	assert_bool(RitualRules.spend_hunt(profile, content, at)).is_true()
	assert_object(profile.summons[1]).is_null()
	assert_object(profile.summons[0]).is_not_null()
	assert_object(profile.summons[2]).is_not_null()
	assert_bool(RitualRules.spend_hunt(profile, content, at)).is_false()


func test_spend_hunt_leaves_what_other_rituals_called() -> void:
	var content: LevelContent = GameData.level_content()
	var profile: Profile = _called(HulkSummon.MAJOR)
	var at: int = HulkSet.summoned(content, profile.summons[0]).level_seed
	assert_bool(RitualRules.spend_hunt(profile, content, at)).is_false()
	assert_object(profile.summons[0]).is_not_null()
