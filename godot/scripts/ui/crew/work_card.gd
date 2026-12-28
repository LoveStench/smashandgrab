class_name WorkCard
extends VBoxContainer
## An NPC's quest on CREW: what it is, how far along, what it brings, and one
## button (TAKE IT, then HAND IN once it is met). Rewards that wait for stash
## room are listed under it. Rules: QuestRules, SideQuestRules, ClaimRules.

const NO_WORK := "You have done everything they asked for."

var crew: Crew


func show_npc(owner_crew: Crew) -> void:
	crew = owner_crew
	ScreenParts.clear(self)
	var news: CrewNews = crew.screen.deeds.crew_news()
	var story: QuestDef = news.story_of(crew.npc_id)
	var side: SideQuestDef = news.side_of(crew.npc_id)
	if story != null and not _is_done(story):
		_story_card(story)
	elif side != null:
		_side_card(side)
	else:
		var box: VBoxContainer = ScreenParts.card(self, UiStyle.QUEST)
		ScreenParts.styled(box, "NO WORK NOW", &"QuestTitle")
		ScreenParts.label(box, NO_WORK, UiStyle.MUTE, true)
	_claims()


func _is_done(quest: QuestDef) -> bool:
	return QuestRules.state_of(crew.screen.profile, quest) == QuestRules.DONE


func _story_card(quest: QuestDef) -> void:
	var screen: MothershipScreen = crew.screen
	var box: VBoxContainer = ScreenParts.card(self, UiStyle.QUEST)
	ScreenParts.styled(box, quest.name.to_upper(), &"QuestTitle", true)
	var biome: BiomeDef = screen.content.biomes.get(quest.biome)
	var room: String = quest.room if not quest.room.is_empty() else "quest room"
	ScreenParts.label(box, "%s hulks, %s" % [biome.name, room], UiStyle.PAPER, true)
	var pays: String = "Pays %s" % QuestRules.reward_words(quest, screen.catalog)
	if QuestRules.can_hand_in(screen.profile, quest):
		ScreenParts.label(box, "It is in your stash.")
		ScreenParts.label(box, pays, UiStyle.MUTE, true)
		_act(box, "HAND IN", crew.hand_in)
		return
	if QuestRules.is_available(screen.profile, quest):
		ScreenParts.label(box, pays, UiStyle.MUTE, true)
		_act(box, "TAKE IT", crew.take_work)
		return
	var item: String = screen.catalog.item(quest.item).name
	ScreenParts.label(box, "%s: not found yet" % item, UiStyle.PAPER, true)
	ScreenParts.label(box, pays, UiStyle.MUTE, true)


func _side_card(quest: SideQuestDef) -> void:
	var screen: MothershipScreen = crew.screen
	var box: VBoxContainer = ScreenParts.card(self, UiStyle.QUEST)
	ScreenParts.styled(box, quest.name.to_upper(), &"QuestTitle", true)
	ScreenParts.label(box, quest.text, UiStyle.PAPER, true)
	if not quest.note.is_empty():
		ScreenParts.label(box, quest.note, UiStyle.MUTE, true)
	var state: String = SideQuestRules.state_of(screen.profile, quest)
	if state == QuestRules.ACTIVE:
		_progress(box, SideQuestRules.progress(screen.profile, quest), quest.objective.count)
	ScreenParts.label(box, SideQuestRules.reward_words(quest, screen.catalog), UiStyle.MUTE, true)
	if state == QuestRules.AVAILABLE:
		_act(box, "TAKE IT", crew.take_work)
	elif SideQuestRules.is_ready(screen.profile, quest):
		_act(box, "HAND IN", crew.hand_in)


func _act(box: VBoxContainer, words: String, does: Callable) -> void:
	var made: Button = ScreenParts.button(box, words, does, &"PrimarySmall")
	made.name = "Action"
	made.custom_minimum_size = Vector2(0, 36)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _progress(box: VBoxContainer, held: int, wanted: int) -> void:
	var line: HBoxContainer = ScreenParts.row(box)
	var bar := ProgressBar.new()
	bar.max_value = wanted
	bar.value = held
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	ScreenParts.label(line, "%d of %d" % [held, wanted])


func _claims() -> void:
	var claims: Array[PodSlot] = crew.screen.profile.claims
	if claims.is_empty():
		return
	var names := PackedStringArray()
	for thing: PodSlot in claims:
		names.append(crew.screen.catalog.item(thing.item_id).name)
	var box: VBoxContainer = ScreenParts.card(self, UiStyle.DANGER)
	ScreenParts.styled(box, "WAITING FOR STASH ROOM", &"TitleS")
	ScreenParts.label(box, ", ".join(names), UiStyle.PAPER, true)


## The action button, or null.
func action() -> Button:
	return find_child("Action", true, false) as Button
