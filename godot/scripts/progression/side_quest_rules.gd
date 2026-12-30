class_name SideQuestRules
extends RefCounted
## The NPCs' side lines and radiant quests in a save (Draft 51). One quest at
## a time per NPC: accept it on CREW, meet its objective in raids, hand it in
## on CREW. Nothing is taken at the hand-in: what you brought home is yours.
## States share Profile.quests with the story quests; progress is in
## Profile.quest_progress. The caller autosaves after each change.


## The NPC's quest now: the first of the line not done, then radiant quests.
## Null for an NPC with neither.
static func current(profile: Profile, content: ProgressionContent, npc: String) -> SideQuestDef:
	for quest: SideQuestDef in content.line_of(npc):
		if state_of(profile, quest) != QuestRules.DONE:
			return quest
	var radiant: RadiantDef = content.radiant_of(npc)
	if radiant == null:
		return null
	var number: int = int(profile.radiant_done.get(npc, 0))
	# An accepted one keeps the ritual level it was offered at, or a ritual
	# would swap it for another.
	var level: int = profile.ritual_level
	if profile.quests.has(RadiantDef.quest_id(npc, number)):
		level = int(profile.radiant_level.get(npc, level))
	return radiant.roll(profile.offer_seed, number, content.value_name, level)


static func state_of(profile: Profile, quest: SideQuestDef) -> String:
	return profile.quests.get(quest.id, QuestRules.AVAILABLE)


## How many of the NPC's line are done.
static func done_in_line(profile: Profile, content: ProgressionContent, npc: String) -> int:
	var count: int = 0
	for quest: SideQuestDef in content.line_of(npc):
		count += 1 if state_of(profile, quest) == QuestRules.DONE else 0
	return count


## The highest tier open in the NPC's tree: 1, plus one per quest done.
static func open_tier(profile: Profile, content: ProgressionContent, npc: String) -> int:
	return 1 + done_in_line(profile, content, npc)


static func progress(profile: Profile, quest: SideQuestDef) -> int:
	return mini(int(profile.quest_progress.get(quest.id, 0)), quest.objective.count)


static func is_ready(profile: Profile, quest: SideQuestDef) -> bool:
	return (
		state_of(profile, quest) == QuestRules.ACTIVE
		and progress(profile, quest) >= quest.objective.count
	)


static func accept(profile: Profile, quest: SideQuestDef) -> bool:
	if state_of(profile, quest) != QuestRules.AVAILABLE:
		return false
	profile.quests[quest.id] = QuestRules.ACTIVE
	profile.quest_progress[quest.id] = 0
	if quest.is_radiant():
		profile.radiant_level[quest.npc] = profile.ritual_level
	return true


## What the giver hands you with the bounty: an upgrade, and things for the stash. A
## blueprint you know already is left out.
static func give_start(profile: Profile, quest: SideQuestDef, catalog: ItemCatalog) -> void:
	if not quest.gives_upgrade.is_empty():
		profile.unlocks[quest.gives_upgrade] = 1
	var things: Dictionary = quest.gives_items.duplicate()
	for id: String in quest.gives_items:
		if catalog.item(id).kind == "blueprint" and BenchRules.knows(profile, id, catalog):
			things.erase(id)
	QuestRules.give_items(profile, things, catalog)


## Something was made at the bench: every "craft" bounty you took moves by one.
static func count_craft(profile: Profile, content: ProgressionContent) -> void:
	for quest: SideQuestDef in accepted(profile, content):
		if quest.objective.kind == "craft":
			profile.quest_progress[quest.id] = mini(
				progress(profile, quest) + 1,
				quest.objective.count,
			)


## "Bring me": what is in the stash counts for a line quest, however it got there,
## and stays counted. Not for one that is about a raid survived, nor for radiant
## quests: you keep the things, so the same ones would pay again and again. True
## if any quest moved.
static func count_home(profile: Profile, content: ProgressionContent, catalog: ItemCatalog) -> bool:
	var moved: bool = false
	for quest: SideQuestDef in accepted(profile, content):
		var asks: ObjectiveDef = quest.objective
		if quest.is_radiant() or asks.without_dying or asks.one_run:
			continue
		var held: int = 0
		for slot: PodSlot in profile.stash.slots:
			held += slot.count if asks.counts_item(catalog.item(slot.item_id)) else 0
		held = mini(held, asks.count)
		if held > progress(profile, quest):
			profile.quest_progress[quest.id] = held
			moved = true
	return moved


## Hands a met quest in: a line quest is done for good; a radiant one pays,
## leaves the save and makes room for the next. False unless is_ready.
static func hand_in(profile: Profile, quest: SideQuestDef, catalog: ItemCatalog) -> bool:
	if not is_ready(profile, quest):
		return false
	profile.quest_progress.erase(quest.id)
	profile.bit_pool.add(quest.reward_bits)
	QuestRules.give_items(profile, quest.reward_items, catalog)
	if quest.is_radiant():
		profile.quests.erase(quest.id)
		profile.radiant_done[quest.npc] = int(profile.radiant_done.get(quest.npc, 0)) + 1
	else:
		profile.quests[quest.id] = QuestRules.DONE
	return true


## Every accepted side and radiant quest, in NPC order.
static func accepted(profile: Profile, content: ProgressionContent) -> Array[SideQuestDef]:
	var found: Array[SideQuestDef] = []
	for npc: String in content.npcs():
		var quest: SideQuestDef = current(profile, content, npc)
		if quest != null and state_of(profile, quest) == QuestRules.ACTIVE:
			found.append(quest)
	return found


## "Opens tier 2 of the upgrades", or what a radiant quest pays.
static func reward_words(quest: SideQuestDef, catalog: ItemCatalog) -> String:
	if not quest.opens.is_empty():
		return quest.opens
	if not quest.is_radiant():
		return "Opens tier %d of the upgrades" % (quest.order + 1)
	return "Pays " + QuestRules.pay_words(quest.reward_bits, quest.reward_items, catalog)
