extends GdUnitTestSuite
## The words beside the pause menu's buttons (Draft 67).

var _catalog: ItemCatalog = GameData.catalog()


func _story() -> QuestDef:
	var quest := QuestDef.new()
	quest.id = "q"
	quest.name = "Recover it"
	quest.item = "flight_recorder"
	quest.room = "black-box room"
	return quest


func _notes(
	profile: Profile,
	haul: RaidHaul,
	tracked: TrackList = null,
	story: Array[QuestDef] = [],
	tracker: QuestTracker = null,
) -> PauseNotes:
	return PauseNotes.of(
		tracked if tracked != null else TrackList.new(),
		profile,
		haul,
		_catalog,
		story,
		tracker,
	)


func _tracked(titles: Array[String] = ["Thing"]) -> TrackList:
	var made := TrackList.new()
	for title: String in titles:
		var thing := Tracking.new()
		thing.title = title
		thing.parts = { "scrap_plating": 4 }
		made.add(thing)
	return made


func test_notes_tracked_part_counts_home_and_you() -> void:
	var profile: Profile = TestProgress.profile(0, { "scrap_plating": 1 })
	var haul := RaidHaul.new()
	haul.add_item("scrap_plating", 2)
	var notes: PauseNotes = _notes(profile, haul, _tracked())
	assert_str(notes.parts[0][1]).is_equal("1 at home, 2 on you")
	assert_str(notes.parts[0][2]).is_equal("needs 4")
	assert_bool(notes.enough).is_false()
	haul.add_item("scrap_plating", 1)
	assert_bool(_notes(profile, haul, _tracked()).enough).is_true()


func test_notes_two_tracked_things_are_added_up() -> void:
	var notes: PauseNotes = _notes(TestProgress.profile(), RaidHaul.new(), _tracked(["A", "B"]))
	assert_str(notes.title).is_equal("2 things")
	assert_str(notes.parts[0][2]).is_equal("needs 8")


func test_notes_nothing_tracked_is_never_enough() -> void:
	var notes: PauseNotes = _notes(TestProgress.profile(), RaidHaul.new())
	assert_str(notes.title).is_empty()
	assert_bool(notes.enough).is_false()


func test_notes_story_item_goes_from_not_found_to_yours() -> void:
	var haul := RaidHaul.new()
	var profile: Profile = TestProgress.profile()
	assert_str(_notes(profile, haul, null, [_story()]).here[0][1]).is_equal(
		"Black-box room, not found yet.",
	)
	haul.add_item("flight_recorder", 1)
	assert_str(_notes(profile, haul, null, [_story()]).here[0][1]).contains("You have it")


func test_notes_side_quests_split_by_what_this_hulk_can_move() -> void:
	var facts := RunFacts.new()
	facts.biomes = PackedStringArray(["flesh"])
	var here: SideQuestDef = TestProgress.quest({ "kind": "kill", "count": 9 }, "here")
	var away: SideQuestDef = TestProgress.quest(
		{ "kind": "kill", "count": 9, "biome": "science" },
		"away",
	)
	var profile: Profile = TestProgress.profile()
	for quest: SideQuestDef in [here, away]:
		profile.quests[quest.id] = QuestRules.ACTIVE
	var tracker := QuestTracker.new(profile, [here, away], facts)
	var notes: PauseNotes = _notes(profile, RaidHaul.new(), null, [], tracker)
	assert_str(notes.here[0][0]).is_equal("here")
	assert_str(notes.here[0][1]).contains("0 of 9")
	assert_str(notes.elsewhere[0][0]).is_equal("away")
