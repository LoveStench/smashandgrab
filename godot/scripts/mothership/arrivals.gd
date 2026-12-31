class_name Arrivals
extends RefCounted
## Who has come aboard (DESIGN §7, Drafts 93 to 95). In a game that starts with the
## lessons the crew come one by one: one new person each time you come home, dead or
## alive, each with one first bounty that shows how one thing works. Nobody comes
## while two first bounties are open. When all five are done the first round is
## over and everybody has everything. Mother Umbra always waits for the first monster
## part; in the first round for Lee as well. Pure.

## What has to happen before somebody new comes aboard.
enum Wait {
	## Everybody is here.
	NOTHING,
	## Bring something home for the first time.
	HAUL,
	## Hand in one of the two first bounties that are open.
	JOB,
	## Come home from one more raid.
	RUN,
	## Bring home a monster part.
	PART,
}

const ORDER: Array[String] = [
	"bay_boss_gideon",
	"the_good_doctor",
	"chief_engineer_lee",
	RitualDef.KEEPER,
	"mabel_brasswell",
]
const UMBRA_AFTER := "chief_engineer_lee"
const MOST_OPEN := 2


static func is_here(profile: Profile, npc: String) -> bool:
	if npc == RitualDef.KEEPER and not profile.umbra_here:
		return false
	return not profile.crew_round or profile.crew.has(npc)


## Before Mother Umbra comes her first bounty hangs on the board with no name on it
## (Draft 106): from the day Lee is aboard, or at once without the first round.
static func is_note_up(profile: Profile) -> bool:
	if profile.umbra_here:
		return false
	return not profile.crew_round or profile.crew.has(UMBRA_AFTER)


## You have never brought a monster part home: every nest leaves one until you do.
static func needs_part(profile: Profile, catalog: ItemCatalog) -> bool:
	return not profile.umbra_here and not _has_part(profile, catalog)


## Nobody new before you have brought something home once, nor twice in one stay.
static func is_due(profile: Profile) -> bool:
	return profile.extracted > 0 and homecomings(profile) > profile.crew_home


static func homecomings(profile: Profile) -> int:
	return profile.extracted + profile.died


## Lets in whoever comes now and ends the round when it is over. True if anything
## changed.
static func settle(
	profile: Profile,
	catalog: ItemCatalog,
	content: ProgressionContent,
	quests: Dictionary[String, QuestDef],
) -> bool:
	if not profile.crew_round:
		if profile.umbra_here or not _has_part(profile, catalog):
			return false
		profile.umbra_here = true
		return true
	if _is_round_over(profile, content, quests):
		profile.crew_round = false
		return true
	if not is_due(profile):
		return false
	if (
		open_firsts(profile, content, quests) >= MOST_OPEN
		and not _is_called(profile, catalog, content)
	):
		return false
	return bring_next(profile, catalog)


## You took the note and have what it asks for: she comes, however many are waiting.
static func _is_called(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> bool:
	if not is_note_up(profile) or not _has_part(profile, catalog):
		return false
	var line: Array[SideQuestDef] = content.line_of(RitualDef.KEEPER)
	return (
		not line.is_empty() and (SideQuestRules.state_of(profile, line[0]) != QuestRules.AVAILABLE)
	)


## The next one in the order who can come, now. False if there is none.
static func bring_next(profile: Profile, catalog: ItemCatalog) -> bool:
	for npc: String in ORDER:
		if profile.crew.has(npc) or not _can_come(profile, npc, catalog):
			continue
		profile.crew.append(npc)
		profile.crew_home = homecomings(profile)
		if npc == RitualDef.KEEPER:
			profile.umbra_here = true
		return true
	return false


## What the next one to come is waiting for.
static func waits_for(
	profile: Profile,
	catalog: ItemCatalog,
	content: ProgressionContent,
	quests: Dictionary[String, QuestDef],
) -> Wait:
	if not profile.crew_round:
		return Wait.NOTHING if profile.umbra_here else Wait.PART
	if profile.crew.size() >= ORDER.size():
		return Wait.NOTHING
	if profile.extracted == 0:
		return Wait.HAUL
	if open_firsts(profile, content, quests) >= MOST_OPEN:
		return Wait.JOB
	var can_come: bool = ORDER.any(
		func(npc: String) -> bool:
			return not profile.crew.has(npc) and _can_come(profile, npc, catalog),
	)
	return Wait.RUN if can_come else Wait.PART


## How many of those aboard still wait for their first bounty.
static func open_firsts(
	profile: Profile,
	content: ProgressionContent,
	quests: Dictionary[String, QuestDef],
) -> int:
	return profile \
			.crew \
			.filter(
		func(npc: String) -> bool:
			return not is_first_done(profile, npc, content, quests),
	) \
			.size()


## `npc`'s first bounty is handed in; true for one with none.
static func is_first_done(
	profile: Profile,
	npc: String,
	content: ProgressionContent,
	quests: Dictionary[String, QuestDef],
) -> bool:
	var line: Array[SideQuestDef] = content.line_of(npc)
	if not line.is_empty():
		return SideQuestRules.state_of(profile, line[0]) == QuestRules.DONE
	for quest: QuestDef in quests.values():
		if quest.giver == npc:
			return QuestRules.state_of(profile, quest) == QuestRules.DONE
	return true


static func _is_round_over(
	profile: Profile,
	content: ProgressionContent,
	quests: Dictionary[String, QuestDef],
) -> bool:
	return (profile.crew.size() >= ORDER.size() and open_firsts(profile, content, quests) == 0)


static func _can_come(profile: Profile, npc: String, catalog: ItemCatalog) -> bool:
	if npc != RitualDef.KEEPER:
		return true
	return profile.crew.has(UMBRA_AFTER) and _has_part(profile, catalog)


static func _has_part(profile: Profile, catalog: ItemCatalog) -> bool:
	for slot: PodSlot in profile.stash.slots:
		var item: ItemDef = catalog.item(slot.item_id)
		if item != null and item.kind == "monster_part":
			return true
	return false
