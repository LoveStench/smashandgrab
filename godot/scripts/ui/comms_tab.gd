class_name CommsTab
extends Control
## The COMMS tab (Stage 5 step 6, Draft 32 D6-D9): Bay Boss Gideon (name,
## portrait and lines from data/npcs and the quest file), his line, and the
## quest card: status, where to look, whether the story item is in your
## stash, the reward and one button: ACCEPT while the quest is only available
## (owner feedback 2026-12-11; cue quest_accept, its room joins the hulk
## offers), then HAND IN, which pays at once, no confirm (cue quest_complete);
## then the card shows DONE. Below, the claim queue and a
## line when claims moved into the stash. The tab's dot shows when an offer,
## a hand-in or a claim is waiting. Rules: QuestRules, ClaimRules.

const NPC_ID := "bay_boss_gideon"

var screen: MothershipScreen
var npc: NpcDef
## The quest on the card (null when Gideon has none).
var quest: QuestDef
var _news: String = ""

@onready var _portrait: NpcPortrait = $Portrait
@onready var _name: Label = $Head/Name
@onready var _title: Label = $Head/Title
@onready var _line: Label = $Line/Text
@onready var _card: Control = $Quest
@onready var _quest_name: Label = $Quest/Box/Top/Name
@onready var _quest_state: Label = $Quest/Box/Top/State
@onready var _where: Label = $Quest/Box/Where
@onready var _have: Label = $Quest/Box/Have
@onready var _reward: Label = $Quest/Box/Reward
@onready var _hand_in: Button = $Quest/Box/HandIn
@onready var _claims: Label = $Claims/Box/List
@onready var _claims_box: Control = $Claims
@onready var _news_label: Label = $News


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	npc = GameData.npc(NPC_ID)
	quest = _quest_of(NPC_ID)
	_portrait.initials = _initials(npc.name)
	_hand_in.pressed.connect(_on_quest_button)
	_hand_in.focus_mode = Control.FOCUS_NONE


## Gideon's quest: the first open or available one, else the first done one
## (sorted ids).
func _quest_of(giver: String) -> QuestDef:
	var done: QuestDef
	var ids: Array[String] = screen.content.quests.keys()
	ids.sort()
	for id: String in ids:
		var found: QuestDef = screen.content.quests[id]
		if found.giver != giver:
			continue
		var state: String = QuestRules.state_of(screen.profile, found)
		if state == QuestRules.ACTIVE or state == QuestRules.AVAILABLE:
			return found
		if state == QuestRules.DONE and done == null:
			done = found
	return done


func is_modal_open() -> bool:
	return false


## An offer or a hand-in is ready, or a claim is waiting.
func has_news() -> bool:
	return (
		(quest != null and QuestRules.is_available(screen.profile, quest))
		or (quest != null and QuestRules.can_hand_in(screen.profile, quest))
		or not screen.profile.claims.is_empty()
	)


func _on_quest_button() -> void:
	if quest != null and QuestRules.is_available(screen.profile, quest):
		accept()
	else:
		hand_in()


## Takes the available quest: its room is placed from now on (the LAUNCH cards
## are redrawn), and the save is written.
func accept() -> void:
	if quest == null or not QuestRules.accept(screen.profile, quest):
		screen.play(&"kit_deny")
		return
	screen.content.available_quests.erase(quest.id)
	screen.play(&"quest_accept")
	_news = "Accepted: %s." % quest.name
	screen.launch_tab().rebuild()
	screen.changed(false)


func hand_in() -> void:
	if quest == null or not QuestRules.hand_in(screen.profile, quest, screen.catalog):
		screen.play(&"kit_deny")
		return
	screen.content.done_quests[quest.id] = true
	screen.play(&"quest_complete")
	_news = _reward_line()
	screen.launch_tab().rebuild()
	screen.changed(true)


## A line for claims that just moved into the stash.
func note_claims(moved: Array[PodSlot]) -> void:
	var names := PackedStringArray()
	for slot: PodSlot in moved:
		names.append(screen.item_name(slot.item_id))
	_news = "From the claim queue to your stash: %s" % ", ".join(names)


func news_text() -> String:
	return _news_label.text


func line_text() -> String:
	return _line.text


func refresh() -> void:
	_name.text = npc.name.to_upper()
	_title.text = npc.title
	_news_label.text = _news
	_refresh_quest()
	_refresh_claims()
	_line.text = _current_line()


func _current_line() -> String:
	if quest != null and QuestRules.is_available(screen.profile, quest):
		return quest.line_available if not quest.line_available.is_empty() else quest.line_open
	if quest == null or QuestRules.state_of(screen.profile, quest) != QuestRules.ACTIVE:
		if not screen.profile.claims.is_empty():
			return npc.line_claims
		return quest.line_done if quest != null and not quest.line_done.is_empty() else npc.line_idle
	if QuestRules.can_hand_in(screen.profile, quest):
		return quest.line_ready
	return quest.line_open


func _refresh_quest() -> void:
	_card.visible = quest != null
	if quest == null:
		return
	var open: bool = QuestRules.is_open(screen.profile, quest)
	var available: bool = QuestRules.is_available(screen.profile, quest)
	var have: bool = screen.profile.stash.count_of(quest.item) > 0
	_quest_name.text = quest.name.to_upper()
	_quest_state.text = "AVAILABLE" if available else ("STORY" if open else "DONE")
	_quest_state.add_theme_color_override(
		"font_color",
		MothershipScreen.TEAL if not (open or available) else MothershipScreen.GOLD,
	)
	_where.text = "%s hulks · %s" % [
		_biome_name(quest.biome),
		quest.room if not quest.room.is_empty() else "quest room",
	]
	_have.visible = open or available
	_have.text = (
		"%s IN YOUR STASH" % screen.item_name(quest.item)
		if have
		else "%s not in your stash yet" % screen.item_name(quest.item)
	)
	_have.add_theme_color_override(
		"font_color",
		MothershipScreen.TEAL if have else MothershipScreen.MUTE,
	)
	_reward.text = ("Reward: " if open or available else "Paid: ") + _reward_text()
	_hand_in.visible = open or available
	_hand_in.text = "ACCEPT" if available else "HAND IN"
	_hand_in.disabled = open and not have


func _refresh_claims() -> void:
	var claims: Array[PodSlot] = screen.profile.claims
	_claims_box.visible = not claims.is_empty()
	var rows := PackedStringArray()
	for slot: PodSlot in claims:
		rows.append("%s  ·  waits for a free stash slot" % screen.item_name(slot.item_id))
	_claims.text = "CLAIM QUEUE · %d\n%s" % [claims.size(), "\n".join(rows)]


func _reward_text() -> String:
	var parts := PackedStringArray()
	if quest.reward_bits > 0:
		parts.append("%d bits" % quest.reward_bits)
	for item_id: String in quest.reward_items:
		var count: int = int(quest.reward_items[item_id])
		parts.append(
			(
				screen.item_name(item_id)
				if count == 1
				else "%d %s" % [count, screen.item_name(item_id)]
			)
		)
	return " + ".join(parts) if not parts.is_empty() else "nothing"


func _reward_line() -> String:
	var where: String = "in the claim queue" if not screen.profile.claims.is_empty() else "in your stash"
	return "Handed in. Paid %s (%s)." % [
		_reward_text(),
		where if not quest.reward_items.is_empty() else "to the bit pool",
	]


func _biome_name(id: String) -> String:
	var biome: BiomeDef = screen.content.biomes.get(id)
	return biome.name if biome != null else id.capitalize()


static func _initials(full: String) -> String:
	var letters: String = ""
	for word: String in full.split(" ", false):
		if word[0] == word[0].to_upper():
			letters += word[0]
	return letters.right(2)
