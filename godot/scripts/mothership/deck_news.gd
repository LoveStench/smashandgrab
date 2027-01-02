class_name DeckNews
extends RefCounted
## What each place on the deck has for you (Draft 70): how many things can be
## finished there right now, which is what the numbers count: a quest to hand in,
## an upgrade you can pay for, a blueprint to learn, a tracked thing to craft or
## lost gear to rebuild.
## Pure.

## The first giver of story quests, who has no upgrades and no line of quests.
const STORY_GIVER := "bay_boss_gideon"
## Whose bench it is.
const SMITH := "mabel_brasswell"
## The order of the board and of the upgrade tabs. Anyone new goes last.
const ORDER: Array[String] = [
	"chief_engineer_lee",
	"mabel_brasswell",
	"the_good_doctor",
	STORY_GIVER,
	RitualDef.KEEPER,
]

var _profile: Profile
var _catalog: ItemCatalog
var _content: ProgressionContent
var _quests: Dictionary[String, QuestDef] = { }


func _init(
	profile: Profile,
	catalog: ItemCatalog,
	content: ProgressionContent,
	quests: Dictionary[String, QuestDef],
) -> void:
	_profile = profile
	_catalog = catalog
	_content = content
	_quests = quests


## Everyone aboard who gives bounties, in the order of the board.
func givers() -> Array[String]:
	var ids: Array[String] = [STORY_GIVER]
	for id: String in _content.npcs():
		ids.append(id)
	ids = ids.filter(
		func(id: String) -> bool:
			return Arrivals.is_here(_profile, id),
	)
	ids.sort_custom(comes_first)
	return ids


## Whose papers hang on the board: everyone aboard, and whoever left the note.
func signers() -> Array[String]:
	var ids: Array[String] = givers()
	if Arrivals.is_note_up(_profile):
		ids.append(RitualDef.KEEPER)
	return ids


## The note with no name on it is up.
func has_note() -> bool:
	return Arrivals.is_note_up(_profile)


static func comes_first(a: String, b: String) -> bool:
	var first: int = ORDER.find(a) if ORDER.has(a) else ORDER.size()
	var second: int = ORDER.find(b) if ORDER.has(b) else ORDER.size()
	return a < b if first == second else first < second


## The giver's story quest: the first one open or on offer, else the first one
## done, else null (sorted ids). One that waits for a side quest is not there
## until that is handed in and the first round (Arrivals) is over.
func story_of(npc: String) -> QuestDef:
	var done: QuestDef
	var ids: Array[String] = _quests.keys()
	ids.sort()
	for id: String in ids:
		var found: QuestDef = _quests[id]
		if found.giver != npc:
			continue
		var state: String = QuestRules.state_of(_profile, found)
		if state == QuestRules.AVAILABLE and _still_waits(found):
			continue
		if state == QuestRules.ACTIVE or state == QuestRules.AVAILABLE:
			return found
		if state == QuestRules.DONE and done == null:
			done = found
	return done


func _still_waits(quest: QuestDef) -> bool:
	if quest.after.is_empty():
		return false
	return _profile.crew_round or _profile.quests.get(quest.after, "") != QuestRules.DONE


## In the first round (Arrivals) nobody has a second bounty, but for one you have
## taken already: a ritual takes Umbra's (RitualMission).
func side_of(npc: String) -> SideQuestDef:
	var is_note: bool = npc == RitualDef.KEEPER and has_note()
	if npc == STORY_GIVER or not (is_note or Arrivals.is_here(_profile, npc)):
		return null
	if _profile.crew_round and Arrivals.is_first_done(_profile, npc, _content, _quests):
		return _taken_second(npc)
	return SideQuestRules.current(_profile, _content, npc)


func _taken_second(npc: String) -> SideQuestDef:
	var next: SideQuestDef = SideQuestRules.current(_profile, _content, npc)
	if next == null or SideQuestRules.state_of(_profile, next) != QuestRules.ACTIVE:
		return null
	return next


func can_hand_in(npc: String) -> bool:
	if not Arrivals.is_here(_profile, npc):
		return false
	var story: QuestDef = story_of(npc)
	if story != null and QuestRules.can_hand_in(_profile, story):
		return true
	var side: SideQuestDef = side_of(npc)
	return side != null and SideQuestRules.is_ready(_profile, side)


## `npc` has a quest nobody has taken.
func can_take(npc: String) -> bool:
	var story: QuestDef = story_of(npc)
	if story != null and QuestRules.state_of(_profile, story) != QuestRules.DONE:
		return QuestRules.is_available(_profile, story)
	var side: SideQuestDef = side_of(npc)
	return side != null and SideQuestRules.state_of(_profile, side) == QuestRules.AVAILABLE


## You took `npc`'s quest and have not done it yet.
func is_under_way(npc: String) -> bool:
	if can_hand_in(npc):
		return false
	var story: QuestDef = story_of(npc)
	if story != null and QuestRules.is_open(_profile, story):
		return true
	var side: SideQuestDef = side_of(npc)
	return side != null and SideQuestRules.state_of(_profile, side) == QuestRules.ACTIVE


## Nothing to take from the board and nothing to hand in: the next step is a raid.
func is_board_done() -> bool:
	return not has_offer("quests") and count("quests") == 0


func arrival_waits_for() -> Arrivals.Wait:
	return Arrivals.waits_for(_profile, _catalog, _content, _quests)


## A quest waits to be taken in `room`: the yellow mark that leads you there.
func has_offer(room: String) -> bool:
	return room == "quests" and signers().any(can_take)


## Blueprints to learn, tracked recipes with every part there, and a set the
## fabricator can rebuild now.
func at_bench() -> int:
	if not BenchRules.is_open(_profile, _content) or not Arrivals.is_here(_profile, SMITH):
		return 0
	var made: int = BenchRules.learnable(_profile, _catalog).size()
	for id: String in _profile.tracked:
		made += 1 if BenchRules.can_craft(_profile, _catalog.item(id), _catalog) else 0
	var lost: Array[int] = Fabricator.missing(_profile)
	made += 1 if Fabricator.can_make(_profile, lost, _catalog) else 0
	return made


## How many things can be finished in `room` (RoomList) now.
func count(room: String) -> int:
	var sum: int = 0
	match room:
		"quests":
			for npc: String in givers():
				sum += 1 if can_hand_in(npc) else 0
		"bench":
			sum = at_bench()
		"upgrades":
			for tree: TreeDef in _content.trees:
				if Arrivals.is_here(_profile, tree.npc):
					sum += UpgradeRules.buyable(_profile, _content, tree)
	return sum
