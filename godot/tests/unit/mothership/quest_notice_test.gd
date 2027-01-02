extends GdUnitTestSuite
## The papers on the quest board (Draft 70): one from each giver, with what it needs
## now, and words that fit the paper.

const STORY := "recover_flight_recorder"
const LEE := "chief_engineer_lee"
## The paper has room for two lines this wide in the giver's hand.
const WIDE := 256.0

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func after_test() -> void:
	Session.reset()


func _papers(profile: Profile) -> Array[QuestNotice]:
	var level: LevelContent = Session.level_content()
	var news := DeckNews.new(profile, _catalog, _content, level.quests)
	return QuestNotice.all(news, profile, _catalog, level)


func _paper_of(profile: Profile, npc: String) -> QuestNotice:
	for found: QuestNotice in _papers(profile):
		if found.npc == npc:
			return found
	return null


func test_notice_offer_then_open_then_ready() -> void:
	var profile: Profile = TestProgress.profile()
	var side: SideQuestDef = SideQuestRules.current(profile, _content, LEE)
	assert_int(_paper_of(profile, LEE).state).is_equal(QuestNotice.State.OFFER)
	SideQuestRules.accept(profile, side)
	assert_int(_paper_of(profile, LEE).state).is_equal(QuestNotice.State.OPEN)
	profile.quest_progress[side.id] = side.objective.count
	var ready: QuestNotice = _paper_of(profile, LEE)
	assert_int(ready.state).is_equal(QuestNotice.State.READY)
	assert_int(ready.have).is_equal(ready.need)


func test_notice_says_the_tier_it_opens() -> void:
	assert_str(_paper_of(TestProgress.profile(), LEE).opens).is_equal("SHIP 2")
	assert_str(_paper_of(TestProgress.profile(), RitualDef.KEEPER).opens).is_equal("ALTAR 1")


func test_notice_story_is_ready_with_its_item_and_gone_when_done() -> void:
	var profile: Profile = TestProgress.profile()
	profile.quests[STORY] = QuestRules.ACTIVE
	assert_int(_paper_of(profile, DeckNews.STORY_GIVER).state).is_equal(QuestNotice.State.OPEN)
	ProfileDebug.add_item(profile, "flight_recorder", 1, _catalog)
	assert_int(_paper_of(profile, DeckNews.STORY_GIVER).state).is_equal(QuestNotice.State.READY)
	profile.quests[STORY] = QuestRules.DONE
	assert_object(_paper_of(profile, DeckNews.STORY_GIVER)).is_null()


func test_notice_every_giver_can_sign() -> void:
	for npc: String in DeckNews.ORDER:
		assert_str(QuestNotice.category(npc)).override_failure_message(npc).is_not_empty()
		assert_str(QuestNotice.signature(npc)).override_failure_message(npc).is_not_empty()


func test_notice_every_quest_has_a_picture() -> void:
	for quest: SideQuestDef in _content.side_quests:
		var icon: String = QuestNotice.icon_for(quest.objective, _catalog)
		assert_bool(UiIcons.NAMES.has(icon) or LootIcons.NAMES.has(icon)) \
				.override_failure_message("%s: %s" % [quest.id, icon]) \
				.is_true()


func test_notice_lines_fit_two_lines_of_handwriting() -> void:
	var lines := PackedStringArray()
	for quest: QuestDef in Session.level_content().quests.values():
		lines.append_array([quest.line_available, quest.line_open, quest.line_ready])
	for quest: SideQuestDef in _content.side_quests:
		lines.append_array([quest.line_open, quest.line_ready])
	for radiant: RadiantDef in _content.radiants:
		lines.append_array([radiant.line_open, radiant.line_ready])
	assert_array(Array(_too_long(lines))).is_empty()


func _too_long(lines: PackedStringArray) -> PackedStringArray:
	var font: Font = UiStyle.font(&"TapeText")
	var px: int = Ink.size_of(&"TapeText")
	var room: float = font.get_height(px) * 2.0 + 1.0
	var long := PackedStringArray()
	for line: String in lines:
		if font.get_multiline_string_size(line, 0, WIDE, px).y > room:
			long.append(line)
	return long


## Draft 106: before she comes nothing on the paper says whose it is.
func test_notice_of_umbra_before_she_comes_has_no_name() -> void:
	var profile: Profile = TestProgress.profile()
	profile.umbra_here = false
	var note: QuestNotice = _paper_of(profile, RitualDef.KEEPER)
	assert_str(note.signed()).is_equal(QuestNotice.NOBODY)
	assert_str(note.opens).is_empty()
	SideQuestRules.accept(profile, SideQuestRules.current(profile, _content, RitualDef.KEEPER))
	profile.quest_progress["umbra_bring_pieces"] = 2
	assert_int(_paper_of(profile, RitualDef.KEEPER).state).is_equal(QuestNotice.State.OPEN)
	profile.umbra_here = true
	assert_int(_paper_of(profile, RitualDef.KEEPER).state).is_equal(QuestNotice.State.READY)
	assert_str(_paper_of(profile, RitualDef.KEEPER).signed()).is_equal("Mother Umbra")


## Chief Lee's own line comes first, and the two never share the board (Draft 110).
func test_notice_lee_asks_for_the_chip_only_after_the_second_bounty() -> void:
	var chip: QuestDef = Session.level_content().quests["recover_filtration_chip"]
	var profile: Profile = TestProgress.profile()
	profile.quests[chip.id] = QuestRules.AVAILABLE
	assert_str(_paper_of(profile, LEE).line).is_not_equal(chip.line_available)
	profile.quests["lee_spare_parts"] = QuestRules.DONE
	assert_str(_paper_of(profile, LEE).line).is_not_equal(chip.line_available)
	profile.quests[chip.after] = QuestRules.DONE
	assert_str(_paper_of(profile, LEE).line).is_equal(chip.line_available)
	profile.quests[chip.id] = QuestRules.DONE
	assert_str(_paper_of(profile, LEE).line).is_not_equal(chip.line_available)
