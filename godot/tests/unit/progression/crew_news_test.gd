extends GdUnitTestSuite
## What each NPC has for you (Draft 67): the numbers count only what can be
## finished now.

const STORY := "recover_flight_recorder"

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func _news(profile: Profile) -> CrewNews:
	return CrewNews.new(profile, _catalog, _content, Session.level_content().quests)


func after_test() -> void:
	Session.reset()


func test_news_new_game_has_offers_and_no_numbers() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([STORY]), 7)
	assert_int(_news(profile).total()).is_equal(0)
	assert_bool(_news(profile).has_offer(CrewNews.GIDEON)).is_true()


func test_news_counts_a_hand_in_and_an_upgrade() -> void:
	var tree: TreeDef = _content.trees[0]
	var node: UpgradeNode = tree.nodes[0]
	var profile: Profile = TestProgress.profile(node.bits, node.parts)
	profile.quests[STORY] = QuestRules.ACTIVE
	assert_int(_news(profile).count(tree.npc)).is_equal(1)
	assert_int(_news(profile).count(CrewNews.GIDEON)).is_equal(0)
	ProfileDebug.add_item(profile, "flight_recorder", 1, _catalog)
	assert_int(_news(profile).count(CrewNews.GIDEON)).is_equal(1)


func test_news_blueprint_to_learn_waits_for_the_bench() -> void:
	var profile: Profile = TestProgress.profile(0, { "shotgun_blueprint": 1 })
	assert_int(_news(profile).to_learn("mabel_brasswell")).is_equal(0)
	profile.unlocks["gun_bench"] = 1
	assert_int(_news(profile).to_learn("mabel_brasswell")).is_equal(1)
	assert_int(_news(profile).to_learn(CrewNews.GIDEON)).is_equal(0)


## Draft 69: with nothing to do there, a room says how far your work is.
func test_news_progress_words_follow_the_work_you_took() -> void:
	var tree: TreeDef = _content.trees[0]
	var profile: Profile = TestProgress.profile()
	var side: SideQuestDef = _news(profile).side_of(tree.npc)
	assert_str(_news(profile).progress_words(tree.npc)).is_equal("Nothing now")
	profile.quests[side.id] = QuestRules.ACTIVE
	profile.quest_progress[side.id] = 2
	assert_str(_news(profile).progress_words(tree.npc)).is_equal(
		"2 of %d done" % side.objective.count
	)
	profile.quests[STORY] = QuestRules.ACTIVE
	assert_str(_news(profile).progress_words(CrewNews.GIDEON)).is_equal("Job not done yet")
