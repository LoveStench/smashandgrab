extends GdUnitTestSuite

var _content: ProgressionContent
var _tree: TreeDef


func before_test() -> void:
	_content = TestProgress.content()
	_tree = _content.trees[0]


func _verdict(profile: Profile, index: int) -> UpgradeRules.Verdict:
	return UpgradeRules.verdict(profile, _content, _tree, _tree.nodes[index])


func test_buy_takes_bits_and_parts_and_keeps_the_unlock() -> void:
	var profile: Profile = TestProgress.profile(15, { "scrap_plating": 3 })
	var result: UpgradeRules.Verdict = UpgradeRules.buy(profile, _content, _tree, _tree.nodes[0])
	assert_int(result).is_equal(UpgradeRules.Verdict.OK)
	assert_int(profile.bit_pool.bits).is_equal(5)
	assert_int(profile.stash.count_of("scrap_plating")).is_equal(1)
	assert_bool(profile.unlocks.has("a")).is_true()


func test_buy_short_of_parts_changes_nothing() -> void:
	var profile: Profile = TestProgress.profile(15, { "scrap_plating": 1 })
	var result: UpgradeRules.Verdict = UpgradeRules.buy(profile, _content, _tree, _tree.nodes[0])
	assert_int(result).is_equal(UpgradeRules.Verdict.NO_PARTS)
	assert_int(profile.bit_pool.bits).is_equal(15)
	assert_int(profile.stash.count_of("scrap_plating")).is_equal(1)
	assert_dict(profile.unlocks).is_empty()


func test_verdict_short_of_bits_says_so() -> void:
	assert_int(_verdict(TestProgress.profile(9, { "scrap_plating": 9 }), 0)).is_equal(
		UpgradeRules.Verdict.NO_BITS
	)


func test_verdict_second_node_waits_for_the_first() -> void:
	var profile: Profile = TestProgress.profile(99, { "scrap_plating": 9 })
	assert_int(_verdict(profile, 1)).is_equal(UpgradeRules.Verdict.NOT_NEXT)
	profile.unlocks["a"] = 1
	assert_int(_verdict(profile, 0)).is_equal(UpgradeRules.Verdict.OWNED)
	assert_int(_verdict(profile, 1)).is_equal(UpgradeRules.Verdict.OK)


func test_verdict_tier_two_opens_with_the_side_quest() -> void:
	var profile: Profile = TestProgress.profile(99, { "scrap_plating": 9 })
	profile.unlocks["a"] = 1
	profile.unlocks["b"] = 1
	assert_int(_verdict(profile, 2)).is_equal(UpgradeRules.Verdict.TIER_LOCKED)
	assert_bool(UpgradeRules.can_buy_next(profile, _content, _tree)).is_false()
	profile.quests["first"] = QuestRules.DONE
	assert_int(_verdict(profile, 2)).is_equal(UpgradeRules.Verdict.OK)
	assert_bool(UpgradeRules.can_buy_next(profile, _content, _tree)).is_true()


func test_next_node_all_owned_is_null() -> void:
	var profile: Profile = TestProgress.profile()
	for node: UpgradeNode in _tree.nodes:
		profile.unlocks[node.id] = 1
	assert_object(UpgradeRules.next_node(profile, _tree)).is_null()
	assert_int(UpgradeRules.owned_in(profile, _tree)).is_equal(3)
	assert_bool(UpgradeRules.can_buy_next(profile, _content, _tree)).is_false()
