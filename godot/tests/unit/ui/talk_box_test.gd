extends GdUnitTestSuite
## What somebody says at a hand-in and the reward under it never touch (playtest
## 2026-12-30: the reward stood on the words of the flight recorder).


## Everything anybody says over a reward.
func _thanks() -> PackedStringArray:
	var lines := PackedStringArray()
	for quest: QuestDef in Session.level_content().quests.values():
		lines.append(quest.line_done)
	for quest: SideQuestDef in Session.progression().side_quests:
		lines.append(quest.line_done)
	for npc: String in CrewFaces.ORDER:
		lines.append(GameData.npc(npc).line_next)
	return lines


func test_talk_every_thanks_fits_over_its_reward() -> void:
	var box: TalkBox = auto_free(TalkBox.new())
	add_child(box)
	for line: String in _thanks():
		if line.is_empty():
			continue
		box.say(GameData.npc(DeckNews.STORY_GIVER), PackedStringArray([line]), "DONE")
		box.show_pay(QuestNotice.new(), GameData.catalog())
		await get_tree().process_frame
		assert_float(box.words_high()).override_failure_message(line).is_less_equal(
			box.words_box().size.y
		)


func test_talk_words_end_where_the_reward_begins() -> void:
	var box: TalkBox = auto_free(TalkBox.new())
	add_child(box)
	box.say(GameData.npc(DeckNews.STORY_GIVER), PackedStringArray(["Good."]), "DONE")
	assert_float(box.words_box().end.y).is_less_equal(TalkBox.CHIPS.y)
	box.show_pay(QuestNotice.new(), GameData.catalog())
	assert_float(box.words_box().end.y).is_less_equal(TalkBox.CHIPS.y)
