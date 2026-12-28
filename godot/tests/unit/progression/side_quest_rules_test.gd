extends GdUnitTestSuite

var _content: ProgressionContent
var _catalog: ItemCatalog = GameData.catalog()


func before_test() -> void:
	_content = TestProgress.content()


func _current(profile: Profile) -> SideQuestDef:
	return SideQuestRules.current(profile, _content, TestProgress.NPC)


## Accepts, meets and hands in the NPC's quest.
func _finish_one(profile: Profile) -> SideQuestDef:
	var quest: SideQuestDef = _current(profile)
	SideQuestRules.accept(profile, quest)
	profile.quest_progress[quest.id] = quest.objective.count
	assert_bool(SideQuestRules.hand_in(profile, quest, _catalog)).is_true()
	return quest


func test_accept_once_then_hand_in_only_when_met() -> void:
	var profile: Profile = TestProgress.profile()
	var quest: SideQuestDef = _current(profile)
	assert_bool(SideQuestRules.hand_in(profile, quest, _catalog)).is_false()
	assert_bool(SideQuestRules.accept(profile, quest)).is_true()
	assert_bool(SideQuestRules.accept(profile, quest)).is_false()
	profile.quest_progress[quest.id] = quest.objective.count - 1
	assert_bool(SideQuestRules.hand_in(profile, quest, _catalog)).is_false()


func test_hand_in_line_quest_opens_the_next_tier() -> void:
	var profile: Profile = TestProgress.profile()
	assert_int(SideQuestRules.open_tier(profile, _content, TestProgress.NPC)).is_equal(1)
	_finish_one(profile)
	assert_int(SideQuestRules.open_tier(profile, _content, TestProgress.NPC)).is_equal(2)


func test_radiant_comes_after_the_line_pays_and_changes() -> void:
	var profile: Profile = TestProgress.profile()
	_finish_one(profile)
	var first: SideQuestDef = _finish_one(profile)
	assert_bool(first.is_radiant()).is_true()
	assert_int(profile.bit_pool.bits).is_equal(first.reward_bits)
	assert_int(int(profile.radiant_done[TestProgress.NPC])).is_equal(1)
	assert_bool(profile.quests.has(first.id)).is_false()
	var second: SideQuestDef = _current(profile)
	assert_str(second.id).is_not_equal(first.id)
	assert_str(second.name).is_not_equal(first.name)


func test_radiant_same_seed_and_number_is_the_same_quest() -> void:
	var def: RadiantDef = TestProgress.radiant()
	for number: int in 20:
		var one: SideQuestDef = def.roll(42, number, _content.value_name)
		var two: SideQuestDef = def.roll(42, number, _content.value_name)
		assert_str(one.text).is_equal(two.text)
		assert_int(one.objective.count).is_equal(two.objective.count)
		assert_int(one.reward_bits).is_equal(two.reward_bits)
		assert_bool(one.text.contains("{")).is_false()


func test_accepted_lists_only_active_quests() -> void:
	var profile: Profile = TestProgress.profile()
	assert_array(SideQuestRules.accepted(profile, _content)).is_empty()
	SideQuestRules.accept(profile, _current(profile))
	assert_int(SideQuestRules.accepted(profile, _content).size()).is_equal(1)


func test_progression_save_round_trip_keeps_counts_and_unlocks() -> void:
	var profile: Profile = TestProgress.profile()
	SideQuestRules.accept(profile, _current(profile))
	profile.quest_progress["first"] = 7
	profile.radiant_done[TestProgress.NPC] = 3
	profile.unlocks["a"] = 1
	profile.unlocks[BenchRules.PREFIX + "rpg_blueprint"] = 1
	var json: Variant = JSON.parse_string(JSON.stringify(SaveCodec.encode(profile)))
	var back: Profile = SaveCodec.new(_catalog).decode(json)
	assert_int(back.quest_progress["first"]).is_equal(7)
	assert_int(back.radiant_done[TestProgress.NPC]).is_equal(3)
	assert_bool(back.unlocks.has("a")).is_true()
	assert_bool(BenchRules.is_learned(back, "rpg_blueprint")).is_true()


## Four monster parts asked for, with `extra` conditions, taken with some at home.
func _bring(extra: Dictionary = { }) -> ProgressionContent:
	var asks: Dictionary = { "kind": "bring", "count": 4, "item_kind": "monster_part" }
	asks.merge(extra)
	var content: ProgressionContent = TestProgress.content()
	content.side_quests = [TestProgress.quest(asks, "bring", 1)]
	return content


func _counted(items: Dictionary, content: ProgressionContent) -> int:
	var profile: Profile = TestProgress.profile(0, items)
	SideQuestRules.accept(profile, content.side_quests[0])
	SideQuestRules.count_home(profile, content, GameData.catalog())
	return SideQuestRules.progress(profile, content.side_quests[0])


## Bug, owner 2026-12-28: 49 monster parts at home and the quest said 0/4.
func test_count_home_counts_what_is_in_the_stash() -> void:
	assert_int(_counted({ "glass_eye": 3, "meat_jaw": 3, "scrap_plating": 9 }, _bring())).is_equal(
		4
	)
	assert_int(_counted({ "glass_eye": 2 }, _bring())).is_equal(2)
	assert_int(_counted({ "scrap_plating": 9 }, _bring())).is_equal(0)


func test_count_home_leaves_a_quest_about_surviving_alone() -> void:
	assert_int(_counted({ "glass_eye": 9 }, _bring({ "without_dying": true }))).is_equal(0)


func test_count_home_never_takes_progress_back() -> void:
	var content: ProgressionContent = _bring()
	var profile: Profile = TestProgress.profile(0, { "glass_eye": 1 })
	SideQuestRules.accept(profile, content.side_quests[0])
	profile.quest_progress["bring"] = 3
	assert_bool(SideQuestRules.count_home(profile, content, GameData.catalog())).is_false()
	assert_int(SideQuestRules.progress(profile, content.side_quests[0])).is_equal(3)
