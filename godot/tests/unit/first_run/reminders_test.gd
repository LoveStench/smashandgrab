extends GdUnitTestSuite
## The crew's reminders on the deck (Draft 106): one at a time, once each time home,
## and never about a place you have been to.

const LEE := "chief_engineer_lee"

var _content: ProgressionContent = GameData.progression()


func after_test() -> void:
	Session.reset()


func _news(profile: Profile) -> DeckNews:
	return DeckNews.new(profile, GameData.catalog(), _content, Session.level_content().quests)


## A bounty of Lee's to hand in, and nothing else to do on the ship.
func _with_one_done() -> Profile:
	var profile: Profile = TestProgress.profile()
	profile.crew_round = true
	profile.crew.assign([LEE])
	profile.umbra_here = true
	profile.quests["lee_spare_parts"] = QuestRules.ACTIVE
	profile.quest_progress["lee_spare_parts"] = 4
	return profile


func test_next_names_a_place_with_something_for_you() -> void:
	var profile: Profile = _with_one_done()
	assert_str(Reminders.next(profile, _news(profile))).is_equal("quests")


func test_next_nothing_to_do_is_empty() -> void:
	var profile: Profile = _with_one_done()
	profile.quest_progress["lee_spare_parts"] = 0
	assert_str(Reminders.next(profile, _news(profile))).is_empty()


func test_tended_place_waits_until_you_come_home_again() -> void:
	var profile: Profile = _with_one_done()
	Reminders.tend(profile, "quests")
	assert_str(Reminders.next(profile, _news(profile))).is_empty()
	profile.died += 1
	assert_str(Reminders.next(profile, _news(profile))).is_equal("quests")


func test_tend_other_places_are_not_kept() -> void:
	var profile: Profile = _with_one_done()
	Reminders.tend(profile, MothershipScreen.DECK)
	assert_dict(profile.tended).is_empty()


func test_tended_survives_a_save() -> void:
	var profile: Profile = _with_one_done()
	Reminders.tend(profile, "quests")
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(SaveCodec.encode(profile))
	assert_dict(back.tended).is_equal(profile.tended)
