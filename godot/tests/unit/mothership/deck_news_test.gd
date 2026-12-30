extends GdUnitTestSuite
## What each place on the deck has for you (Draft 70): the numbers count only what
## can be finished now.

const STORY := "recover_flight_recorder"

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func after_test() -> void:
	Session.reset()


func _news(profile: Profile) -> DeckNews:
	return DeckNews.new(profile, _catalog, _content, Session.level_content().quests)


func test_news_new_game_has_no_numbers() -> void:
	var news: DeckNews = _news(Profile.new_game(1, PackedStringArray([STORY]), 7))
	for room: String in RoomList.IDS:
		assert_int(news.count(room)).override_failure_message(room).is_equal(0)


func test_news_quests_count_a_hand_in() -> void:
	var profile: Profile = TestProgress.profile()
	profile.quests[STORY] = QuestRules.ACTIVE
	assert_int(_news(profile).count("quests")).is_equal(0)
	ProfileDebug.add_item(profile, "flight_recorder", 1, _catalog)
	assert_int(_news(profile).count("quests")).is_equal(1)
	assert_bool(_news(profile).can_hand_in(DeckNews.STORY_GIVER)).is_true()


func test_news_quest_not_taken_is_an_offer_until_you_take_it() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([STORY]), 7)
	assert_bool(_news(profile).can_take(DeckNews.STORY_GIVER)).is_true()
	assert_bool(_news(profile).has_offer("quests")).is_true()
	assert_bool(_news(profile).has_offer("shop")).is_false()
	profile.quests[STORY] = QuestRules.ACTIVE
	assert_bool(_news(profile).can_take(DeckNews.STORY_GIVER)).is_false()


func test_news_no_offer_once_every_quest_is_taken() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([STORY]), 7)
	profile.quests[STORY] = QuestRules.ACTIVE
	for npc: String in _content.npcs():
		var side: SideQuestDef = _news(profile).side_of(npc)
		if side != null:
			assert_bool(_news(profile).has_offer("quests")).is_true()
			SideQuestRules.accept(profile, side)
	assert_bool(_news(profile).has_offer("quests")).is_false()


func test_news_upgrades_count_every_one_you_can_pay_for() -> void:
	var node: UpgradeNode = _content.trees[0].nodes[0]
	var profile: Profile = TestProgress.profile(node.bits, node.parts)
	assert_int(_news(profile).count("upgrades")).is_greater_equal(1)
	profile.bit_pool.bits = 0
	assert_int(_news(profile).count("upgrades")).is_equal(0)


func test_news_bench_waits_until_it_is_bought() -> void:
	var profile: Profile = TestProgress.profile(0, { "shotgun_blueprint": 1 })
	assert_int(_news(profile).count("bench")).is_equal(0)
	profile.unlocks["gun_bench"] = 1
	assert_int(_news(profile).count("bench")).is_equal(1)


func test_news_bench_counts_a_tracked_craft_with_its_parts() -> void:
	var profile: Profile = TestProgress.profile(0, _catalog.item("shotgun").recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	assert_int(_news(profile).count("bench")).is_equal(0)
	profile.tracked = ["shotgun"]
	assert_int(_news(profile).count("bench")).is_equal(1)


func test_news_givers_stand_in_the_order_of_the_board() -> void:
	assert_array(_news(TestProgress.profile()).givers()).is_equal(DeckNews.ORDER)
	assert_bool(DeckNews.comes_first("mother_umbra", "someone_new")).is_true()


func test_news_story_giver_has_no_side_quest() -> void:
	assert_object(_news(TestProgress.profile()).side_of(DeckNews.STORY_GIVER)).is_null()


func test_news_quest_is_under_way_until_it_can_be_handed_in() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([STORY]), 7)
	assert_bool(_news(profile).is_under_way(DeckNews.STORY_GIVER)).is_false()
	profile.quests[STORY] = QuestRules.ACTIVE
	assert_bool(_news(profile).is_under_way(DeckNews.STORY_GIVER)).is_true()
	ProfileDebug.add_item(profile, "flight_recorder", 1, _catalog)
	assert_bool(_news(profile).is_under_way(DeckNews.STORY_GIVER)).is_false()
