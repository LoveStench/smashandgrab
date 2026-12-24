extends GdUnitTestSuite
## The hulk offer (DESIGN §8, Stage 4 plan D6) and the required procgen
## sweeps: every implemented biome is among the three hulks on offer, and
## every active quest's room exists in at least one of them.

const SWEEP := 500
const QUEST_SWEEP := 60

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()


func test_hulks_offer_has_three_hulks() -> void:
	assert_int(HulkSet.offer(_content, 1).size()).is_equal(3)


func test_hulks_same_seed_same_offer() -> void:
	var a: Array[HulkDef] = HulkSet.offer(_content, 99)
	var b: Array[HulkDef] = HulkSet.offer(_content, 99)
	for k: int in 3:
		assert_str(a[k].name).is_equal(b[k].name)
		assert_array(Array(a[k].biomes)).is_equal(Array(b[k].biomes))
		assert_int(a[k].level_seed).is_equal(b[k].level_seed)


func test_hulks_sweep_every_biome_offered() -> void:
	var failed := PackedStringArray()
	for k: int in SWEEP:
		var missing: PackedStringArray = HulkSet.missing_biomes(
			_content,
			HulkSet.offer(_content, k),
		)
		if not missing.is_empty():
			failed.append("offer %d misses %s" % [k, missing])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func test_hulks_sweep_quest_room_exists() -> void:
	var failed := PackedStringArray()
	for k: int in QUEST_SWEEP:
		var hulks: Array[HulkDef] = HulkSet.offer(_content, 5000 + k)
		for quest: QuestDef in _content.active_quests():
			if not _quest_room_offered(hulks, quest):
				failed.append("offer %d has no room for %s" % [5000 + k, quest.id])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func _quest_room_offered(hulks: Array[HulkDef], quest: QuestDef) -> bool:
	for hulk: HulkDef in hulks:
		if hulk.has_biome(quest.biome):
			var level: GeneratedLevel = LevelGenerator.generate(_content, hulk)
			if level.problems.is_empty() and level.quest_rooms.has(quest.id):
				return true
	return false


func test_hulks_each_blend_two_or_three_distinct_biomes() -> void:
	for k: int in 100:
		for hulk: HulkDef in HulkSet.offer(_content, k):
			assert_int(hulk.biomes.size()).is_between(HulkSet.MIN_BIOMES, HulkSet.MAX_BIOMES)
			for biome: String in hulk.biomes:
				assert_int(hulk.biomes.count(biome)).is_equal(1)


func test_hulks_only_implemented_biomes() -> void:
	for hulk: HulkDef in HulkSet.offer(_content, 3):
		for biome: String in hulk.biomes:
			assert_bool(_content.implemented_biomes().has(biome)).is_true()


func test_hulks_size_within_the_generator_ranges() -> void:
	var gen: GenDef = _content.gen
	for k: int in 100:
		for hulk: HulkDef in HulkSet.offer(_content, k):
			assert_int(hulk.width_slots).is_between(gen.hulk_width_min, gen.hulk_width_max)
			assert_int(hulk.height_slots).is_between(gen.hulk_height_min, gen.hulk_height_max)


## Draft 59: the ritual level's odds, not a weight of its own, make it rare. It
## first comes up at level 3 (8% of small hulks).
func test_hulks_good_luck_is_rare_but_comes_up() -> void:
	var odds: Dictionary = GameData.rituals().odds_at(3)
	var tally: Dictionary[String, int] = { }
	for k: int in SWEEP:
		for hulk: HulkDef in HulkSet.offer(_content, k, odds):
			tally[hulk.difficulty.name] = tally.get(hulk.difficulty.name, 0) + 1
	assert_int(tally["Good Luck!"]).is_between(1, SWEEP * HulkSet.COUNT / 10)
	for name: String in ["Medium", "Hard", "Extreme"]:
		assert_int(tally[name]).override_failure_message(name).is_greater(tally["Good Luck!"])


func test_hulks_difficulties_get_harder_and_pay_better() -> void:
	var names: Array[String] = []
	for k: int in _content.difficulties.size():
		var def: DifficultyDef = _content.difficulties[k]
		names.append(def.name)
		if k == 0:
			continue
		var easier: DifficultyDef = _content.difficulties[k - 1]
		assert_int(def.danger).is_greater(easier.danger)
		assert_float(def.spawn_scale).is_greater(easier.spawn_scale)
		assert_float(def.tough).is_greater(easier.tough)
		assert_float(def.loot_bonus).is_greater(easier.loot_bonus)
		assert_float(def.crowd).is_greater(easier.crowd)
		assert_int(def.top_tier()).is_greater_equal(easier.top_tier())
		assert_int(def.sleeper_kinds.size()).is_greater_equal(easier.sleeper_kinds.size())
	assert_array(names).is_equal(["Easy", "Medium", "Hard", "Extreme", "Good Luck!"])


func test_difficulty_scales_sleeper_caps_and_leaves_no_cap_alone() -> void:
	var hard: DifficultyDef = DifficultyDef.from_dict({ "tough": 0.2 })
	assert_int(hard.sleeper_cap(4)).is_equal(8)
	assert_int(hard.sleeper_cap(-1)).is_equal(-1)
	assert_int(DifficultyDef.new().sleeper_cap(4)).is_equal(4)


func test_difficulty_pick_from_none_is_a_plain_one() -> void:
	var none: Array[DifficultyDef] = []
	assert_str(DifficultyDef.pick(none, RandomNumberGenerator.new()).name).is_equal("Medium")


func test_hulks_names_are_distinct() -> void:
	var hulks: Array[HulkDef] = HulkSet.offer(_content, 12)
	assert_str(hulks[0].name).is_not_equal(hulks[1].name)
	assert_str(hulks[1].name).is_not_equal(hulks[2].name)


func test_hulks_names_numbered_when_the_list_runs_short() -> void:
	var content := LevelContent.new()
	content.gen = GenDef.new()
	content.biomes = _content.biomes
	var hulks: Array[HulkDef] = HulkSet.offer(content, 1)
	assert_str(hulks[2].name).is_equal("Hulk 3")


func test_hulks_missing_biomes_names_the_gap() -> void:
	var hulks: Array[HulkDef] = [
		HulkDef.make("A", PackedStringArray(["industrial"]), Vector2i(5, 4), DifficultyDef.new(), 1)
	]
	assert_array(Array(HulkSet.missing_biomes(_content, hulks))).contains_exactly(
		["flesh", "science"]
	)


## Draft 32: once a quest is done in the save its room stops being placed.
func test_hulks_sweep_done_quest_room_is_not_placed() -> void:
	var content: LevelContent = GameData.level_content()
	var quest_id: String = "recover_flight_recorder"
	content.done_quests[quest_id] = true
	var failed := PackedStringArray()
	for k: int in 20:
		for hulk: HulkDef in HulkSet.offer(content, 7000 + k):
			var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
			if level.quest_rooms.has(quest_id) or level.quest_items.size() > 0:
				failed.append("offer %d %s still has the room" % [7000 + k, hulk.name])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func test_hulks_done_quest_is_not_active() -> void:
	var content: LevelContent = GameData.level_content()
	content.done_quests["recover_flight_recorder"] = true
	assert_array(content.active_quests()).is_empty()


## Owner feedback 2026-12-11: an available quest's room is not placed until it is
## accepted on COMMS.
func test_hulks_available_quest_is_not_active() -> void:
	var content: LevelContent = GameData.level_content()
	content.available_quests["recover_flight_recorder"] = true
	assert_array(content.active_quests()).is_empty()


func test_hulks_sweep_available_quest_room_is_not_placed() -> void:
	var content: LevelContent = GameData.level_content()
	var quest_id: String = "recover_flight_recorder"
	content.available_quests[quest_id] = true
	var failed := PackedStringArray()
	for k: int in 20:
		for hulk: HulkDef in HulkSet.offer(content, 7100 + k):
			var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
			if level.quest_rooms.has(quest_id) or level.quest_items.size() > 0:
				failed.append("offer %d %s still has the room" % [7100 + k, hulk.name])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func _named(difficulty_id: String) -> DifficultyDef:
	for def: DifficultyDef in _content.difficulties:
		if def.id == difficulty_id:
			return def
	return null


func test_difficulty_only_the_top_two_give_prismatic() -> void:
	var tops: Array = _content.difficulties.map(
		func(def: DifficultyDef) -> String:
			return def.top_rarity,
	)
	assert_array(tops).is_equal(["rare", "epic", "epic", "prismatic", "prismatic"])


func test_difficulty_easy_luck_is_super_low() -> void:
	assert_float(_named("easy").lucky_chance).is_between(0.0001, 0.02)


func test_difficulty_only_good_luck_has_elites() -> void:
	for def: DifficultyDef in _content.difficulties:
		assert_bool(def.elite_share > 0.0).is_equal(def.id == "good_luck")


func test_difficulty_every_biome_filler_may_sleep_everywhere() -> void:
	for def: DifficultyDef in _content.difficulties:
		for biome: BiomeDef in _content.biomes.values():
			if biome.is_implemented():
				assert_bool(def.may_sleep(biome.filler())).is_true()


func test_difficulty_levels_hold_only_its_sleeper_kinds() -> void:
	for def: DifficultyDef in _content.difficulties:
		var seen: Dictionary[String, bool] = { }
		for s: int in 12:
			var biomes := PackedStringArray(["industrial", "science", "flesh"])
			var hulk := HulkDef.make("T", biomes, Vector2i(7, 5), def, 900 + s)
			var level: GeneratedLevel = LevelGenerator.generate(_content, hulk)
			for id: String in LevelLayout.parse(level.rows()).enemy_ids:
				seen[id] = true
		seen.erase("nest")
		for id: String in seen:
			assert_bool(def.may_sleep(id)).override_failure_message(def.name + " " + id).is_true()


func test_difficulty_roll_mix_follows_the_weights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var heavy: int = 0
	for k: int in 1000:
		heavy += 1 if DifficultyDef.roll_mix({ "a": 9.0, "b": 1.0 }, rng) == "a" else 0
	assert_int(heavy).is_between(860, 940)
	assert_str(DifficultyDef.roll_mix({ }, rng)).is_empty()


func test_difficulty_cross_check_reports_empty_and_bad_mixes() -> void:
	var problems: String = "\n".join(
		DifficultyDef.cross_check({ "arrivals": { }, "tough_arrivals": { "brute": 0.0 } })
	)
	assert_str(problems).contains("arrivals needs at least one enemy")
	assert_str(problems).contains("tough_arrivals 'brute' weight must be a number above 0")


## With no odds given every difficulty comes up (the ritual level's odds are
## HulkOffer's business, Draft 59).
func test_hulks_small_offer_rolls_every_difficulty() -> void:
	var seen: Dictionary[String, bool] = { }
	for k: int in SWEEP:
		for hulk: HulkDef in HulkSet.offer(_content, k):
			seen[hulk.difficulty.id] = true
	assert_int(seen.size()).is_equal(_content.difficulties.size())


func test_session_offer_is_the_event_hulk_then_three_small() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	var offer: Array[HulkDef] = Session.offer()
	assert_int(offer.size()).is_equal(4)
	assert_bool(offer[0].is_event).is_true()
	assert_bool(Session.offer() == offer).is_true()
	Session.reset()


## Draft 45: choosing does not use the hulk up; each launch is a new part.
func test_session_choose_keeps_the_offer_and_builds_a_new_part_each_launch() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	var offer: Array[HulkDef] = Session.offer()
	var first: HulkDef = Session.choose_hulk(offer[1])
	var second: HulkDef = Session.choose_hulk(offer[1])
	assert_str(first.name).is_equal(offer[1].name)
	assert_int(first.level_seed).is_not_equal(second.level_seed)
	assert_int(Session.profile.launches).is_equal(2)
	assert_bool(Session.offer() == offer).is_true()
	Session.reset()


func test_session_offer_changes_when_the_small_window_ends() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	var before_offer: Array[HulkDef] = Session.offer()
	Session.clock_override = 1_000_000 + Session.offer_def().small_window_seconds
	var after_offer: Array[HulkDef] = Session.offer()
	assert_int(after_offer[1].level_seed).is_not_equal(before_offer[1].level_seed)
	Session.reset()


## Draft 59: rituals replace the paid reroll.
func test_session_minor_ritual_changes_only_the_hulk_it_names() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	var before_offer: Array[HulkDef] = Session.offer()
	_do_minor()
	var after_offer: Array[HulkDef] = Session.offer()
	assert_int(after_offer[0].level_seed).is_equal(before_offer[0].level_seed)
	assert_int(after_offer[1].level_seed).is_not_equal(before_offer[1].level_seed)
	assert_int(after_offer[2].level_seed).is_equal(before_offer[2].level_seed)
	Session.reset()


func _do_minor() -> void:
	ProfileDebug.add_item(Session.profile, "rust_finger", 4, GameData.catalog())
	var done: bool = RitualRules.minor(
		Session.profile,
		Session.rituals(),
		GameData.catalog(),
		Session.level_content().implemented_biomes(),
		0,
		RitualRules.ANY,
		{ "rust_finger": 4 },
		4,
	)
	assert_bool(done).is_true()


## Draft 31, kept through Drafts 44 and 59: the offer survives a reload.
func test_session_offer_survives_reload() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	_do_minor()
	var seeds: Array[int] = []
	for hulk: HulkDef in Session.offer():
		seeds.append(hulk.level_seed)
	var saved: Profile = SaveCodec.new(GameData.catalog()).decode(SaveCodec.encode(Session.profile))
	Session.reset()
	Session.clock_override = 1_000_000
	Session.use_profile(saved)
	var again: Array[int] = []
	for hulk: HulkDef in Session.offer():
		again.append(hulk.level_seed)
	assert_array(again).is_equal(seeds)
	Session.reset()


func test_session_current_hulk_takes_the_first_small_hulk() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	var first_small: HulkDef = Session.offer()[1]
	assert_str(Session.current_hulk().name).is_equal(first_small.name)
	Session.reset()


func test_session_prebuilt_level_is_the_same_as_building_it_now() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	Session.choose(1)
	var direct: GeneratedLevel = LevelGenerator.generate(Session.level_content(), Session.hulk)
	Session.prebuild_level()
	var prebuilt: GeneratedLevel = Session.take_level()
	assert_int(prebuilt.checksum()).is_equal(direct.checksum())
	Session.reset()


func test_session_take_level_without_a_prebuild_builds_it() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	Session.choose(2)
	assert_int(Session.take_level().checksum()).is_equal(
		LevelGenerator.generate(Session.level_content(), Session.hulk).checksum()
	)
	Session.reset()


func test_session_prebuild_for_another_hulk_is_not_used() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	Session.choose(1)
	Session.prebuild_level()
	Session.choose(2)
	assert_str(Session.take_level().hulk.name).is_equal(Session.hulk.name)
	Session.reset()


## The raid gets its layout and floor ready made from the worker.
func test_session_prebuild_brings_the_layout_and_floor() -> void:
	Session.reset()
	Session.offer_seed = 321
	Session.clock_override = 1_000_000
	Session.choose(1)
	Session.prebuild_level()
	var build: LevelPrebuild = Session.take_build()
	var rows: PackedStringArray = build.take().rows()
	var again: LevelLayout = LevelLayout.parse(rows)
	assert_vector(build.layout.player_start).is_equal(again.player_start)
	assert_int(build.layout.grid.width).is_equal(rows[0].length())
	assert_bool(build.floor_plan.tiles.is_empty()).is_false()
	Session.reset()
