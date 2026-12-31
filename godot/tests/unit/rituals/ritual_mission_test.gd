extends GdUnitTestSuite
## Umbra's bounties to launch at a hulk you called (Draft 107): the ritual takes the
## bounty, the hulk waits, and launching is enough.

var _content: ProgressionContent = GameData.progression()


func _profile(taught: int, by: String = HulkSummon.MINOR) -> Profile:
	var profile: Profile = TestProgress.profile()
	for quest: SideQuestDef in _content.line_of(RitualDef.KEEPER).slice(0, taught):
		profile.quests[quest.id] = QuestRules.DONE
	for k: int in HulkSet.COUNT:
		profile.summons[k] = HulkSummon.make(k + 1, "hard", PackedStringArray(["flesh"]), by)
	return profile


func _launch(profile: Profile, called_by: String) -> void:
	var facts := RunFacts.new()
	facts.called_by = called_by
	facts.ritual_level = profile.ritual_level
	facts.difficulties = PackedStringArray(["easy", "medium", "hard"])
	var tracker := QuestTracker.new(profile, SideQuestRules.accepted(profile, _content), facts)
	tracker.on_launch(profile)
	RitualMission.settle(profile, _content)


func test_begin_takes_the_bounty_and_holds_the_hulk() -> void:
	var profile: Profile = _profile(1)
	assert_bool(RitualMission.begin(profile, _content, HulkSummon.MINOR, 2)).is_true()
	assert_str(profile.quests["umbra_ask_nicely"]).is_equal(QuestRules.ACTIVE)
	assert_int(RitualMission.held(profile)).is_equal(2)
	assert_str(RitualMission.held_by(profile)).is_equal(HulkSummon.MINOR)


func test_begin_again_holds_only_the_new_one() -> void:
	var profile: Profile = _profile(1)
	RitualMission.begin(profile, _content, HulkSummon.MINOR, 2)
	RitualMission.begin(profile, _content, HulkSummon.MINOR, 0)
	assert_int(RitualMission.held(profile)).is_equal(0)
	assert_bool(profile.summons[2].held).is_false()


func test_begin_other_kind_of_ritual_holds_nothing() -> void:
	var profile: Profile = _profile(3)
	assert_bool(RitualMission.begin(profile, _content, HulkSummon.MINOR, 0)).is_false()
	assert_int(RitualMission.held(profile)).is_equal(-1)


func test_begin_between_the_missions_holds_nothing() -> void:
	assert_bool(RitualMission.begin(_profile(2), _content, HulkSummon.MINOR, 0)).is_false()
	assert_bool(RitualMission.begin(_profile(5), _content, HulkSummon.MAJOR, 0)).is_false()


func test_launch_at_the_called_hulk_meets_it_and_lets_it_go() -> void:
	var profile: Profile = _profile(1)
	RitualMission.begin(profile, _content, HulkSummon.MINOR, 1)
	_launch(profile, HulkSummon.MINOR)
	assert_int(profile.quest_progress["umbra_ask_nicely"]).is_equal(1)
	assert_int(RitualMission.held(profile)).is_equal(-1)


func test_launch_elsewhere_keeps_it_waiting() -> void:
	var profile: Profile = _profile(1)
	RitualMission.begin(profile, _content, HulkSummon.MINOR, 1)
	_launch(profile, "")
	assert_int(profile.quest_progress["umbra_ask_nicely"]).is_equal(0)
	assert_int(RitualMission.held(profile)).is_equal(1)


func test_launch_counted_stays_after_a_death() -> void:
	var profile: Profile = _profile(3, HulkSummon.MAJOR)
	profile.ritual_level = 1
	RitualMission.begin(profile, _content, HulkSummon.MAJOR, 1)
	var facts := RunFacts.new()
	facts.ritual_level = 1
	facts.difficulties = PackedStringArray(["easy", "medium", "hard"])
	var tracker := QuestTracker.new(profile, SideQuestRules.accepted(profile, _content), facts)
	tracker.on_launch(profile)
	tracker.finish(profile, false)
	assert_int(profile.quest_progress["umbra_mean_it"]).is_equal(1)


func test_held_hulk_survives_a_save() -> void:
	var summon: HulkSummon = HulkSummon.make(3, "hard", PackedStringArray(["flesh"]), "major")
	summon.held = true
	assert_bool(HulkSummon.from_dict(summon.to_dict()).held).is_true()
	var older: Dictionary = summon.to_dict()
	older.erase("held")
	assert_bool(HulkSummon.from_dict(older).held).is_false()


## In the first round her second paper shows once the ritual has taken it.
func test_deck_news_first_round_shows_the_bounty_a_ritual_took() -> void:
	var profile: Profile = _profile(1)
	profile.crew_round = true
	profile.crew.assign(Arrivals.ORDER)
	var news := DeckNews.new(profile, GameData.catalog(), _content, { })
	assert_object(news.side_of(RitualDef.KEEPER)).is_null()
	RitualMission.begin(profile, _content, HulkSummon.MINOR, 1)
	assert_str(news.side_of(RitualDef.KEEPER).id).is_equal("umbra_ask_nicely")
