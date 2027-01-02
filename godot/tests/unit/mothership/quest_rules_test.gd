extends GdUnitTestSuite
## QuestRules and ClaimRules (Stage 5 step 6, Draft 32): the hand-in, the
## claim queue settling, quest state in a save and story items freed once
## their quest is done.

const QUEST_ID := "recover_flight_recorder"

var _catalog: ItemCatalog
var _content: LevelContent
var _quest: QuestDef


func before_test() -> void:
	_catalog = GameData.catalog()
	_content = GameData.level_content()
	_quest = _content.quests[QUEST_ID]


## A save with the quest accepted (a new game only offers it; see _available).
func _profile(stash_ids: Array[String], bits: int = 0) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 7)
	profile.quests[QUEST_ID] = QuestRules.ACTIVE
	profile.bit_pool.bits = bits
	for id: String in stash_ids:
		var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), id, 1)]
		profile.stash.store(kept)
	return profile


func _filled(count: int, with_recorder: bool) -> Profile:
	var ids: Array[String] = []
	if with_recorder:
		ids.append("flight_recorder")
	while ids.size() < count:
		ids.append("scrap_plating")
	return _profile(ids)


func test_quest_data_reward_is_250_bits_and_a_rifle() -> void:
	assert_int(_quest.reward_bits).is_equal(250)
	assert_array(_quest.reward_items.keys()).contains_exactly(["rifle"])
	assert_int(int(_quest.reward_items["rifle"])).is_equal(1)
	assert_str(_quest.giver).is_equal("bay_boss_gideon")


func test_quest_state_of_defaults_to_the_data_status() -> void:
	assert_str(QuestRules.state_of(Profile.new(), _quest)).is_equal("active")


func test_quest_can_hand_in_needs_the_item_in_the_stash() -> void:
	assert_bool(QuestRules.can_hand_in(_profile([]), _quest)).is_false()
	assert_bool(QuestRules.can_hand_in(_profile(["flight_recorder"]), _quest)).is_true()


func test_quest_hand_in_removes_exactly_one_story_item() -> void:
	var profile: Profile = _profile(["flight_recorder", "flight_recorder", "scrap_plating"])
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_true()
	assert_int(profile.stash.count_of("flight_recorder")).is_equal(1)
	assert_int(profile.stash.count_of("scrap_plating")).is_equal(1)


func test_quest_hand_in_pays_bits_and_the_rifle_and_is_done() -> void:
	var profile: Profile = _profile(["flight_recorder"], 40)
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_true()
	assert_int(profile.bit_pool.bits).is_equal(290)
	assert_int(profile.stash.count_of("rifle")).is_equal(1)
	assert_str(profile.quests[QUEST_ID]).is_equal("done")
	assert_array(profile.claims).is_empty()


func test_quest_hand_in_rifle_uses_the_slot_the_recorder_freed() -> void:
	var profile: Profile = _filled(60, true)
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_true()
	assert_int(profile.stash.used()).is_equal(60)
	assert_int(profile.stash.count_of("rifle")).is_equal(1)
	assert_array(profile.claims).is_empty()


func test_quest_hand_in_over_capacity_sends_the_rifle_to_claims() -> void:
	var profile: Profile = _filled(61, true)
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_true()
	assert_int(profile.stash.count_of("rifle")).is_equal(0)
	assert_int(profile.claims.size()).is_equal(1)
	assert_str(profile.claims[0].item_id).is_equal("rifle")


func test_quest_hand_in_twice_is_refused_without_change() -> void:
	var profile: Profile = _profile(["flight_recorder", "flight_recorder"])
	QuestRules.hand_in(profile, _quest, _catalog)
	var bits: int = profile.bit_pool.bits
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(bits)
	assert_int(profile.stash.count_of("flight_recorder")).is_equal(1)


func test_quest_hand_in_without_the_item_is_refused() -> void:
	var profile: Profile = _profile([], 10)
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(10)
	assert_str(profile.quests[QUEST_ID]).is_equal("active")


func test_quest_reward_slots_split_by_stack_size() -> void:
	var quest := QuestDef.new()
	quest.reward_items = { "scrap_plating": 120 }
	var stack: int = _catalog.item("scrap_plating").stack
	var slots: Array[PodSlot] = QuestRules.reward_slots(Profile.new(), quest, _catalog)
	assert_int(slots.size()).is_equal(ceili(120.0 / stack))
	assert_int(slots[0].count).is_equal(mini(stack, 120))


func test_quest_done_ids_lists_only_done_quests() -> void:
	var profile := Profile.new()
	profile.quests = { "a": "done", "b": "active", "c": "done" }
	assert_array(Array(QuestRules.done_ids(profile))).contains_exactly(["a", "c"])


func test_story_item_while_quest_open_is_not_freed() -> void:
	var freed: Dictionary[String, bool] = QuestRules.freed_items(_profile([]), _content.quests)
	assert_bool(freed.has("flight_recorder")).is_false()


func test_story_item_after_quest_done_is_freed() -> void:
	var profile: Profile = _profile([])
	profile.quests[QUEST_ID] = "done"
	var freed: Dictionary[String, bool] = QuestRules.freed_items(profile, _content.quests)
	assert_bool(freed.has("flight_recorder")).is_true()


func test_story_item_after_quest_done_recycles_for_zero_bits() -> void:
	var haul := RaidHaul.new()
	haul.add_item("flight_recorder", 1)
	var sort := PodSort.new(haul, _catalog, GameData.pod(), 60)
	sort.freed = { "flight_recorder": true }
	assert_int(sort.send(sort.slots[0].uid)).is_equal(0)
	assert_int(sort.recycle()).is_equal(0)
	assert_int(sort.quest_slots()).is_equal(0)


func test_story_item_while_quest_open_is_refused_by_the_recycler() -> void:
	var haul := RaidHaul.new()
	haul.add_item("flight_recorder", 1)
	var sort := PodSort.new(haul, _catalog, GameData.pod(), 60)
	assert_int(sort.send(sort.slots[0].uid)).is_equal(1)


func test_claims_settle_moves_oldest_first_as_many_as_fit() -> void:
	var profile: Profile = _filled(58, false)
	for id: String in ["rifle", "smg", "shotgun"]:
		profile.claims.append(PodSlot.make(profile.take_uid(), id, 1))
	var moved: Array[PodSlot] = ClaimRules.settle(profile, GameData.catalog())
	assert_array(
		moved.map(
			func(s: PodSlot) -> String:
				return s.item_id,
		)
	).contains_exactly(["rifle", "smg"])
	assert_int(profile.stash.used()).is_equal(60)
	assert_int(profile.claims.size()).is_equal(1)
	assert_str(profile.claims[0].item_id).is_equal("shotgun")


func test_claims_settle_with_a_full_stash_moves_nothing() -> void:
	var profile: Profile = _filled(60, false)
	profile.claims.append(PodSlot.make(profile.take_uid(), "rifle", 1))
	assert_array(ClaimRules.settle(profile, GameData.catalog())).is_empty()
	assert_int(profile.claims.size()).is_equal(1)


func test_claims_settle_with_no_claims_moves_nothing() -> void:
	assert_array(ClaimRules.settle(_profile([]), GameData.catalog())).is_empty()


func test_pod_sort_of_stash_keeps_uids_and_removes_recycled() -> void:
	var profile: Profile = _profile(["scrap_plating", "smg"])
	var sort: PodSort = PodSort.of_stash(profile.stash, _catalog, GameData.pod())
	var smg_uid: int = profile.stash.slots[1].uid
	sort.send(smg_uid)
	var gained: int = sort.recycle()
	sort.remove_recycled(profile.stash)
	assert_int(gained).is_equal(_catalog.item("smg").recycle_bits)
	assert_int(profile.stash.used()).is_equal(1)
	assert_str(profile.stash.slots[0].item_id).is_equal("scrap_plating")


func _available(stash_ids: Array[String] = []) -> Profile:
	var profile: Profile = _profile(stash_ids)
	profile.quests[QUEST_ID] = QuestRules.AVAILABLE
	return profile


func test_quest_new_game_makes_the_quest_available() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 1)
	assert_str(QuestRules.state_of(profile, _quest)).is_equal(QuestRules.AVAILABLE)


func test_quest_accept_makes_an_available_quest_active() -> void:
	var profile: Profile = _available()
	assert_bool(QuestRules.accept(profile, _quest)).is_true()
	assert_str(profile.quests[QUEST_ID]).is_equal(QuestRules.ACTIVE)


func test_quest_accept_twice_is_refused() -> void:
	var profile: Profile = _available()
	QuestRules.accept(profile, _quest)
	assert_bool(QuestRules.accept(profile, _quest)).is_false()


func test_quest_accept_a_done_quest_is_refused_without_change() -> void:
	var profile: Profile = _profile([])
	profile.quests[QUEST_ID] = QuestRules.DONE
	assert_bool(QuestRules.accept(profile, _quest)).is_false()
	assert_str(profile.quests[QUEST_ID]).is_equal(QuestRules.DONE)


func test_quest_available_cannot_be_handed_in_even_with_the_item() -> void:
	var profile: Profile = _available(["flight_recorder"])
	assert_bool(QuestRules.can_hand_in(profile, _quest)).is_false()
	assert_bool(QuestRules.hand_in(profile, _quest, _catalog)).is_false()
	assert_int(profile.stash.count_of("flight_recorder")).is_equal(1)


func test_quest_available_ids_lists_only_available_quests() -> void:
	var profile := Profile.new()
	profile.quests = { "a": "available", "b": "active", "c": "available", "d": "done" }
	assert_array(Array(QuestRules.available_ids(profile))).is_equal(["a", "c"])


func test_quest_available_story_item_stays_locked() -> void:
	var profile: Profile = _available(["flight_recorder"])
	assert_bool(QuestRules.freed_items(profile, _content.quests).has("flight_recorder")).is_false()


## A save from before the quest was made is not handed it unasked.
func test_quest_that_waits_is_only_on_offer_in_an_old_save() -> void:
	var chip: QuestDef = _content.quests["recover_filtration_chip"]
	assert_str(QuestRules.state_of(Profile.new(), chip)).is_equal(QuestRules.AVAILABLE)
