extends GdUnitTestSuite
## What the crew say has two lines of room on CREW (Draft 67); a third runs
## under the WORK button.

const WIDE := 620.0


func _too_long(lines: PackedStringArray) -> PackedStringArray:
	var font: Font = UiStyle.font()
	var room: float = font.get_height(UiStyle.SMALL) * 2.0
	var long := PackedStringArray()
	for line: String in lines:
		var tall: float = font.get_multiline_string_size(line, 0, WIDE, UiStyle.SMALL).y
		if tall > room + 1.0:
			long.append(line)
	return long


func test_crew_lines_fit_two_lines() -> void:
	var lines := PackedStringArray()
	var content: ProgressionContent = GameData.progression()
	for id: String in content.npcs() + PackedStringArray([CrewNews.GIDEON]):
		var npc: NpcDef = GameData.npc(id)
		lines.append_array([npc.line_idle, npc.line_claims, npc.talk(), npc.shop()])
	for quest: QuestDef in Session.level_content().quests.values():
		lines.append_array(
			[quest.line_available, quest.line_open, quest.line_ready, quest.line_done],
		)
	for quest: SideQuestDef in content.side_quests:
		lines.append_array([quest.line_open, quest.line_ready, quest.line_done])
	for radiant: RadiantDef in content.radiants:
		lines.append_array([radiant.line_open, radiant.line_ready])
	assert_array(Array(_too_long(lines))).is_empty()
