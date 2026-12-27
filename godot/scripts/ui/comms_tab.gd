class_name CommsTab
extends Control
## The COMMS tab. Stage 8 (Draft 51): the NPCs down the left, each with a badge
## while they have something for you; the one picked on the right with TALK,
## QUESTS, UPGRADES (Mabel) BENCH and SHOP (Draft 60). Opens on Gideon's story quest; the
## others' lists are SideQuestPanel, UpgradePanel, BenchPanel and ShopPanel.
## Gideon's side (Stage 5 step 6, Draft 32 D6-D9): Bay Boss Gideon (name,
## portrait and lines from data/npcs and the quest file), his line, and the
## quest card: status, where to look, whether the story item is in your
## stash, the reward and one button: ACCEPT while the quest is only available
## (owner feedback 2026-12-11; cue quest_accept, its room joins the hulk
## offers), then HAND IN, which pays at once, no confirm (cue quest_complete);
## then the card shows DONE. Below, the claim queue and a
## line when claims moved into the stash. The tab's dot shows when an offer,
## a hand-in or a claim is waiting. Rules: QuestRules, ClaimRules.

## The story quest giver; he has no upgrades.
const NPC_ID := "bay_boss_gideon"

enum Sub {
	TALK,
	QUESTS,
	UPGRADES,
	BENCH,
	SHOP,
}

var screen: MothershipScreen
## The NPC shown.
var npc: NpcDef
var npc_id: String = NPC_ID
var sub: Sub = Sub.QUESTS
var side_quests := SideQuestPanel.new()
var upgrades := UpgradePanel.new()
var bench := BenchPanel.new()
var shop := ShopPanel.new()
## The quest on the card (null when Gideon has none).
var quest: QuestDef
var _news: String = ""
var _npcs: Dictionary[String, NpcDef] = { }
var _rows: Dictionary[String, NpcRow] = { }
var _sub_buttons: Array[Button] = []

@onready var _portrait: NpcPortrait = $Portrait
@onready var _tape: TapeNote = $Tape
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
@onready var _scroll: ScrollContainer = $Scroll
@onready var _body: VBoxContainer = $Scroll/Margin/Body


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	quest = _quest_of(NPC_ID)
	_card.add_theme_stylebox_override("panel", ScreenParts.strip_box(UiStyle.QUEST))
	_make_npcs()
	_make_sub_tabs()
	for panel: VBoxContainer in [side_quests, upgrades, bench, shop]:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.connect(&"said", _say)
		_body.add_child(panel)
	npc = _npcs[NPC_ID]
	_hand_in.pressed.connect(_on_quest_button)
	_hand_in.focus_mode = Control.FOCUS_NONE


func _make_npcs() -> void:
	var ids: PackedStringArray = screen.progression.npcs()
	ids.append(NPC_ID)
	for id: String in ids:
		_npcs[id] = GameData.npc(id)
		var row := NpcRow.new()
		row.setup(_npcs[id], id)
		row.pressed.connect(show_npc.bind(id))
		$Npcs.add_child(row)
		_rows[id] = row


func _make_sub_tabs() -> void:
	for k: int in Sub.size():
		var button: Button = ScreenParts.button($SubTabs, "", show_sub.bind(k), &"TabButton")
		button.toggle_mode = true
		_sub_buttons.append(button)


func _say(news: String) -> void:
	_news = news
	_news_label.text = news


## Shows an NPC, on the same sub-tab if they have it.
func show_npc(id: String, cue: bool = true) -> void:
	npc_id = id
	npc = _npcs[id]
	_news = ""
	if not has_sub(sub):
		sub = Sub.QUESTS
	_scroll.scroll_vertical = 0
	if cue:
		screen.play(&"ui_select")
	refresh()
	if screen.tab == MothershipScreen.Tab.COMMS:
		screen.show_sign(npc_id)


func show_sub(index: int, cue: bool = true) -> void:
	if not has_sub(index as Sub):
		return
	sub = index as Sub
	_scroll.scroll_vertical = 0
	if cue:
		screen.play(&"ui_select")
	refresh()


func npc_row(id: String) -> NpcRow:
	return _rows.get(id)


func sub_button(index: Sub) -> Button:
	return _sub_buttons[index]


func has_sub(index: Sub) -> bool:
	var tree: TreeDef = screen.progression.tree_of(npc_id)
	match index:
		Sub.UPGRADES:
			return tree != null
		Sub.BENCH:
			return tree != null and tree.nodes.any(
					func(node: UpgradeNode) -> bool:
						return node.effect == "bench",
				)
		Sub.SHOP:
			return screen.shop_def.shop_of(npc_id) != null
	return true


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


## The tab's dot: something to collect or buy, or a story quest on offer. Side
## quests on offer only light their NPC's own badge, or with one always on
## offer the dot would never go out.
func has_news() -> bool:
	for id: String in _npcs:
		if id != NPC_ID and (_can_hand_in(id) or _can_buy(id)):
			return true
	return _story_news() or not screen.profile.claims.is_empty()


## The NPC's badge in the list.
func has_badge(id: String) -> bool:
	if id == NPC_ID:
		return _story_news()
	var now: SideQuestDef = SideQuestRules.current(screen.profile, screen.progression, id)
	var offered: bool = (
		now != null and SideQuestRules.state_of(screen.profile, now) == QuestRules.AVAILABLE
	)
	return offered or _can_hand_in(id) or _can_buy(id)


func _can_hand_in(id: String) -> bool:
	var now: SideQuestDef = SideQuestRules.current(screen.profile, screen.progression, id)
	return now != null and SideQuestRules.is_ready(screen.profile, now)


func _can_buy(id: String) -> bool:
	var tree: TreeDef = screen.progression.tree_of(id)
	return tree != null and UpgradeRules.can_buy_next(screen.profile, screen.progression, tree)


func _story_news() -> bool:
	return (
		(quest != null and QuestRules.is_available(screen.profile, quest))
		or (quest != null and QuestRules.can_hand_in(screen.profile, quest))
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
	_portrait.initials = initials_of(npc.name)
	_portrait.accent = UiStyle.WAX if npc_id == RitualDef.KEEPER else UiStyle.department(npc_id)
	_tape.words = str(UiStyle.SIGNS.get(npc_id, [0, "", ""])[2])
	_tape.visible = not _tape.words.is_empty()
	_news_label.text = _news
	for id: String in _rows:
		_rows[id].set_pressed_no_signal(id == npc_id)
		_rows[id].set_badge(has_badge(id))
		_rows[id].set_epic(has_epic(id))
	_refresh_sub_tabs()
	_refresh_quest()
	_refresh_body()
	_refresh_claims()
	_line.text = _current_line()


func _refresh_sub_tabs() -> void:
	var names: Array[String] = ["TALK", "QUESTS", "UPGRADES", "BENCH", "SHOP"]
	var badge: Array[bool] = [false, false, false, false, false]
	if npc_id != NPC_ID:
		badge[Sub.QUESTS] = has_badge(npc_id) and not _can_buy(npc_id) or _can_hand_in(npc_id)
		badge[Sub.UPGRADES] = _can_buy(npc_id)
	for k: int in _sub_buttons.size():
		_sub_buttons[k].visible = has_sub(k as Sub)
		_sub_buttons[k].set_pressed_no_signal(k == sub)
		_sub_buttons[k].text = names[k] + (" !" if badge[k] else "")
	if has_epic(npc_id):
		_sub_buttons[Sub.SHOP].text += " · EPIC"


## The NPC's shop is open with an epic still in it (Draft 60).
func has_epic(id: String) -> bool:
	var keeper: ShopKeeper = screen.shop_def.shop_of(id)
	return (
		keeper != null and ShopRules.is_open(screen.profile, keeper, screen.progression)
		and ShopRules.has_epic(screen.profile, id, screen.catalog)
	)


## The list under the sub-tabs, for everyone but Gideon (his is the card).
func _refresh_body() -> void:
	var mine: bool = npc_id != NPC_ID
	_scroll.visible = mine and sub != Sub.TALK
	side_quests.visible = sub == Sub.QUESTS
	upgrades.visible = sub == Sub.UPGRADES
	bench.visible = sub == Sub.BENCH
	shop.visible = sub == Sub.SHOP
	if not mine:
		return
	match sub:
		Sub.QUESTS:
			side_quests.show_npc(screen, npc_id)
		Sub.UPGRADES:
			upgrades.show_tree(screen, screen.progression.tree_of(npc_id))
		Sub.BENCH:
			bench.show_bench(screen)
		Sub.SHOP:
			shop.show_shop(screen, npc_id)


## What the NPC shown says.
func _current_line() -> String:
	if sub == Sub.SHOP:
		return npc.shop()
	if sub != Sub.QUESTS:
		return npc.talk()
	if npc_id == NPC_ID:
		return _story_line()
	var now: SideQuestDef = SideQuestRules.current(screen.profile, screen.progression, npc_id)
	if now == null:
		return npc.line_idle
	return now.line_ready if SideQuestRules.is_ready(screen.profile, now) else now.line_open


func _story_line() -> String:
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
	_card.visible = quest != null and npc_id == NPC_ID and sub == Sub.QUESTS
	if quest == null:
		return
	var open: bool = QuestRules.is_open(screen.profile, quest)
	var available: bool = QuestRules.is_available(screen.profile, quest)
	var have: bool = screen.profile.stash.count_of(quest.item) > 0
	_quest_name.text = quest.name.to_upper()
	_quest_state.text = "AVAILABLE" if available else ("STORY" if open else "DONE")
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
	_have.theme_type_variation = &"" if have else &"MuteText"
	_reward.text = ("Reward: " if open or available else "Paid: ") + _reward_text()
	_hand_in.visible = open or available
	_hand_in.text = "ACCEPT" if available else "HAND IN"
	_hand_in.disabled = open and not have
	_hand_in.theme_type_variation = &"" if _hand_in.disabled else &"PrimarySmall"


func _refresh_claims() -> void:
	var claims: Array[PodSlot] = screen.profile.claims
	_claims_box.visible = not claims.is_empty() and not _scroll.visible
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


static func initials_of(full: String) -> String:
	var letters: String = ""
	for word: String in full.split(" ", false):
		if word[0] == word[0].to_upper():
			letters += word[0]
	return letters.right(2)
