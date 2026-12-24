class_name SideQuestPanel
extends VBoxContainer
## An NPC's QUESTS list on COMMS (Draft 51): the current quest as a card with
## its progress and one button (ACCEPT, then HAND IN once it is met), then the
## rest of the line as done or later. After the line, radiant quests.

signal said(news: String)

var screen: MothershipScreen
var npc: String = ""


func show_npc(owner_screen: MothershipScreen, npc_id: String) -> void:
	screen = owner_screen
	npc = npc_id
	ScreenParts.clear(self)
	var now: SideQuestDef = current()
	if now != null:
		_card(now)
	for quest: SideQuestDef in screen.progression.line_of(npc):
		if now == null or quest.id != now.id:
			_line(quest)
	var jobs: int = int(screen.profile.radiant_done.get(npc, 0))
	if jobs > 0:
		var words: String = "1 odd job done" if jobs == 1 else "%d odd jobs done" % jobs
		ScreenParts.label(self, words, MothershipScreen.FAINT)


func current() -> SideQuestDef:
	return SideQuestRules.current(screen.profile, screen.progression, npc)


func accept() -> void:
	var quest: SideQuestDef = current()
	if quest == null or not SideQuestRules.accept(screen.profile, quest):
		screen.play(&"kit_deny")
		return
	screen.play(&"quest_accept")
	said.emit("Accepted: %s." % quest.name)
	screen.changed(false)


func hand_in() -> void:
	var quest: SideQuestDef = current()
	if quest == null or not SideQuestRules.hand_in(screen.profile, quest, screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.play(&"quest_complete")
	said.emit("%s done. %s" % [quest.name, reward_text(quest)])
	screen.changed(true)


## "Opens tier 2 of the upgrades", or what a radiant quest pays.
func reward_text(quest: SideQuestDef) -> String:
	if not quest.opens.is_empty():
		return quest.opens
	if not quest.is_radiant():
		return "Opens tier %d of the upgrades" % (quest.order + 1)
	var parts := PackedStringArray(["%d bits" % quest.reward_bits])
	for item_id: String in quest.reward_items:
		parts.append("%d %s" % [int(quest.reward_items[item_id]), screen.item_name(item_id)])
	return "Pays " + " + ".join(parts)


func _card(quest: SideQuestDef) -> void:
	var state: String = SideQuestRules.state_of(screen.profile, quest)
	var ready_now: bool = SideQuestRules.is_ready(screen.profile, quest)
	var box: VBoxContainer = ScreenParts.card(self, MothershipScreen.GOLD)
	var top: HBoxContainer = ScreenParts.row(box)
	var title: Label = ScreenParts.label(top, quest.name.to_upper(), MothershipScreen.GOLD, 15)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var words: String = "AVAILABLE"
	if state == QuestRules.ACTIVE:
		words = "READY" if ready_now else "IN PROGRESS"
	ScreenParts.label(top, words, MothershipScreen.TEAL if ready_now else MothershipScreen.MUTE)
	ScreenParts.label(box, quest.text, MothershipScreen.INK, 12, true)
	if not quest.note.is_empty():
		ScreenParts.label(box, quest.note, MothershipScreen.MUTE)
	if state == QuestRules.ACTIVE:
		_progress(box, quest)
	ScreenParts.label(box, reward_text(quest), MothershipScreen.VIOLET)
	var action: Button = ScreenParts.button(
		box,
		"ACCEPT" if state == QuestRules.AVAILABLE else "HAND IN",
		accept if state == QuestRules.AVAILABLE else hand_in,
	)
	action.name = "Action"
	action.custom_minimum_size = Vector2(150, 30)
	action.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	action.disabled = state == QuestRules.ACTIVE and not ready_now


func _progress(box: VBoxContainer, quest: SideQuestDef) -> void:
	var held: int = SideQuestRules.progress(screen.profile, quest)
	var line: HBoxContainer = ScreenParts.row(box)
	var bar := ProgressBar.new()
	bar.max_value = quest.objective.count
	bar.value = held
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(300, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = MothershipScreen.TEAL
	bar.add_theme_stylebox_override("fill", fill)
	line.add_child(bar)
	ScreenParts.label(line, "%d / %d" % [held, quest.objective.count], MothershipScreen.TEAL)


func _line(quest: SideQuestDef) -> void:
	var done: bool = SideQuestRules.state_of(screen.profile, quest) == QuestRules.DONE
	var line: HBoxContainer = ScreenParts.row(self)
	var colour: Color = MothershipScreen.TEAL if done else MothershipScreen.FAINT
	var shown: Label = ScreenParts.label(
		line,
		quest.name,
		MothershipScreen.MUTE if done else colour,
	)
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ScreenParts.label(line, "DONE" if done else "LATER", colour)
