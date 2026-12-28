class_name CrewNews
extends RefCounted
## What each NPC has for you (Draft 67): what can be finished right now (a
## quest to hand in, an upgrade you can pay for, a blueprint to learn), which is what the numbers
## count, and quests still on offer, which only get a word. Pure.

## The NPC who gives the story quests; he has no tree and no side line.
const GIDEON := "bay_boss_gideon"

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


## Everyone on CREW, in order.
func npcs() -> PackedStringArray:
	var ids: PackedStringArray = _content.npcs()
	ids.append(GIDEON)
	return ids


## The NPC's story quest: the first one open or on offer, else the first one
## done, else null (sorted ids).
func story_of(npc: String) -> QuestDef:
	var done: QuestDef
	var ids: Array[String] = _quests.keys()
	ids.sort()
	for id: String in ids:
		var found: QuestDef = _quests[id]
		if found.giver != npc:
			continue
		var state: String = QuestRules.state_of(_profile, found)
		if state == QuestRules.ACTIVE or state == QuestRules.AVAILABLE:
			return found
		if state == QuestRules.DONE and done == null:
			done = found
	return done


func side_of(npc: String) -> SideQuestDef:
	return SideQuestRules.current(_profile, _content, npc) if npc != GIDEON else null


func can_hand_in(npc: String) -> bool:
	var story: QuestDef = story_of(npc)
	if story != null and QuestRules.can_hand_in(_profile, story):
		return true
	var side: SideQuestDef = side_of(npc)
	return side != null and SideQuestRules.is_ready(_profile, side)


func can_buy(npc: String) -> bool:
	var tree: TreeDef = _content.tree_of(npc)
	return tree != null and UpgradeRules.can_buy_next(_profile, _content, tree)


## Blueprints in the stash the bench can learn, for whoever sells the bench.
func to_learn(npc: String) -> int:
	if not has_bench(npc) or not BenchRules.is_open(_profile, _content):
		return 0
	return BenchRules.learnable(_profile, _catalog).size()


func has_bench(npc: String) -> bool:
	var tree: TreeDef = _content.tree_of(npc)
	return tree != null and tree.nodes.any(
			func(node: UpgradeNode) -> bool:
				return node.effect == "bench",
		)


## A quest on offer that is not taken yet.
func has_offer(npc: String) -> bool:
	var story: QuestDef = story_of(npc)
	if story != null and QuestRules.is_available(_profile, story):
		return true
	var side: SideQuestDef = side_of(npc)
	return side != null and SideQuestRules.state_of(_profile, side) == QuestRules.AVAILABLE


## Nothing to do there now: how far the work you took is, or that there is none.
func progress_words(npc: String) -> String:
	var story: QuestDef = story_of(npc)
	if story != null and QuestRules.is_open(_profile, story):
		return "Job not done yet"
	var side: SideQuestDef = side_of(npc)
	if side == null or SideQuestRules.state_of(_profile, side) != QuestRules.ACTIVE:
		return "Nothing now"
	return "%d of %d done" % [SideQuestRules.progress(_profile, side), side.objective.count]


## How many things can be finished with the NPC now.
func count(npc: String) -> int:
	return (1 if can_hand_in(npc) else 0) + (1 if can_buy(npc) else 0) + to_learn(npc)


func total() -> int:
	var sum: int = 0
	for npc: String in npcs():
		sum += count(npc)
	return sum
