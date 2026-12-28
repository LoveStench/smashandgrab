class_name SideQuestRules
extends RefCounted
## The NPCs' side lines and radiant quests in a save (Draft 51). One quest at
## a time per NPC: accept it on COMMS, meet its objective in raids, hand it in
## on COMMS. Nothing is taken at the hand-in: what you brought home is yours.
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
