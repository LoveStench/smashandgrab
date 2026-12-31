class_name FirstRun
extends RefCounted
## The first run (DESIGN §8, Drafts 93 and 94): which lesson is next, the grey gear
## Gideon gives, and what makes the first upgrade affordable. A lesson shows once in
## a save. Until you have come home once, the easy hulk waits (HulkOffer) and losing
## the grey gear brings more of it. Pure; ShipGuide, RaidLessons and PodLesson show it.


## A new game that starts with the lessons, and with the crew still to come.
static func begin(profile: Profile, with_lessons: bool) -> void:
	profile.lessons_on = with_lessons
	profile.lessons.clear()
	profile.umbra_here = false
	profile.crew_round = with_lessons
	profile.crew.clear()
	profile.crew_home = 0


## No more lessons, for good, and the whole crew at once.
static func skip(profile: Profile) -> void:
	profile.lessons_on = false
	profile.crew_round = false


static func has_seen(profile: Profile, id: String) -> bool:
	return profile.lessons.has(id)


static func see(profile: Profile, id: String) -> void:
	if not profile.lessons.has(id):
		profile.lessons.append(id)


## You have not brought anything home yet: one easy hulk, always the same.
static func holds_easy(profile: Profile) -> bool:
	return profile.lessons_on and profile.extracted == 0


## Gideon's first bounty (the recorder) is not handed in yet: the hulk he sends you
## to is easy too, so the first job you are given is one you can do.
static func holds_easy_bounty(profile: Profile, quests: Dictionary[String, QuestDef]) -> bool:
	if not profile.lessons_on or not profile.crew_round or profile.extracted == 0:
		return false
	return not Arrivals.is_first_done(
		profile,
		DeckNews.STORY_GIVER,
		ProgressionContent.new(),
		quests,
	)


## The walk through the ship after the first raid is not over yet.
static func is_walking(profile: Profile, def: FirstRunDef) -> bool:
	return profile.lessons_on and not has_seen(profile, def.last_of_the_first)


## The first lesson for `where` that was not seen and fits now, or null. `holds`
## takes a LessonDef.WHEN and says whether it is true.
static func next(profile: Profile, def: FirstRunDef, where: String, holds: Callable) -> LessonDef:
	if not profile.lessons_on:
		return null
	for each: LessonDef in def.lessons:
		if each.hint or each.where != where or has_seen(profile, each.id):
			continue
		if not each.after.is_empty() and not has_seen(profile, each.after):
			continue
		if holds.call(each.when):
			return each
	return null


## What to say in `where` when there is no lesson to show: the first hint that is true
## now, or null. Hints are never used up.
static func hint(profile: Profile, def: FirstRunDef, where: String, holds: Callable) -> LessonDef:
	if not profile.lessons_on:
		return null
	for each: LessonDef in def.lessons:
		if not each.hint or each.where != where:
			continue
		if not each.after.is_empty() and not has_seen(profile, each.after):
			continue
		if holds.call(each.when):
			return each
	return null

# --- The grey gear ---


## The pieces of Gideon's kit that lie in the stash, not worn.
static func loose_kit(profile: Profile, def: FirstRunDef) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	for id: String in def.kit:
		for slot: PodSlot in profile.stash.slots:
			if slot.item_id == id:
				found.append(slot)
				break
	return found


## Puts the kit in the stash if you have no gun. False if you need none.
static func outfit(profile: Profile, def: FirstRunDef, catalog: ItemCatalog) -> bool:
	if not holds_easy(profile) or profile.guns[0] != null or not loose_kit(profile, def).is_empty():
		return false
	var kit: Dictionary = { }
	for id: String in def.kit:
		kit[id] = 1
	QuestRules.give_items(profile, kit, catalog)
	return true


## Wears whatever of the kit is loose. True if anything went on.
static func dress(profile: Profile, def: FirstRunDef, catalog: ItemCatalog) -> bool:
	var done: bool = false
	for piece: PodSlot in loose_kit(profile, def):
		var place: LoadoutPlace = LoadoutEdit.place_for(
			profile,
			piece.item_id,
			catalog,
			Upgrades.new(),
		)
		if place != null and LoadoutEdit.held(profile, place) == null:
			done = LoadoutEdit.put(profile, place, piece.uid, catalog) or done
	return done


## Home from a death before the first haul: more grey gear, already on, and the
## lesson that says so. True if it was given.
static func start_again(profile: Profile, def: FirstRunDef, catalog: ItemCatalog) -> bool:
	if profile.died == 0 or not outfit(profile, def, catalog):
		return false
	dress(profile, def, catalog)
	profile.lessons.erase("again")
	profile.lessons.erase("go")
	see(profile, "wear")
	see(profile, "best")
	return true

# --- The first sale and the first upgrade ---


## A thing in the stash that you can well do without: no part the first upgrade
## takes, nothing of a quest or for the altar. The least rare, then the dearest.
static func to_sell(profile: Profile, node: UpgradeNode, catalog: ItemCatalog) -> PodSlot:
	var best: PodSlot = null
	for slot: PodSlot in profile.stash.slots:
		var item: ItemDef = catalog.item(slot.item_id)
		if item.kind in ["quest_story", "monster_part", "blueprint"] or item.recycle_bits <= 0:
			continue
		if profile.stash.count_of(item.id) - slot.count < int(node.parts.get(item.id, 0)):
			continue
		if best == null or _rather(item, slot, catalog.item(best.item_id), best):
			best = slot
	return best


static func _rather(a: ItemDef, held_a: PodSlot, b: ItemDef, held_b: PodSlot) -> bool:
	if a.tier != b.tier:
		return a.tier < b.tier
	if (a.kind == "component") != (b.kind == "component"):
		return b.kind == "component"
	return a.recycle_bits * held_a.count > b.recycle_bits * held_b.count


## Gives what the first upgrade still lacks, so the lesson never ends in "not
## enough". False if it is yours already or there is no room for the parts.
static func make_up(profile: Profile, node: UpgradeNode, catalog: ItemCatalog) -> bool:
	if node == null or profile.unlocks.has(node.id):
		return false
	var short: Dictionary = { }
	for id: String in node.parts:
		var lacks: int = int(node.parts[id]) - profile.stash.count_of(id)
		if lacks > 0:
			short[id] = lacks
	if profile.stash.free_slots() < short.size():
		return false
	QuestRules.give_items(profile, short, catalog)
	profile.bit_pool.add(maxi(node.bits - profile.bit_pool.bits, 0))
	return true

# --- The first shelf a bounty opens ---


## The trees of the console with a bounty done: each has a shelf more than it began
## with. Mabel's is the bench's own.
static func opened_trees(profile: Profile, content: ProgressionContent) -> Array[TreeDef]:
	return content.trees.filter(
		func(tree: TreeDef) -> bool:
			return (
				tree.npc != DeckNews.SMITH
				and SideQuestRules.done_in_line(profile, content, tree.npc) > 0
			),
	)


## What to show you on the newest shelf: something you can pay for, else what costs
## the fewest bits. Null if there is nothing new to buy.
static func new_upgrade(profile: Profile, content: ProgressionContent) -> UpgradeNode:
	var best: UpgradeNode = null
	var can_pay: bool = false
	for tree: TreeDef in opened_trees(profile, content):
		var newest: int = SideQuestRules.open_tier(profile, content, tree.npc)
		for node: UpgradeNode in tree.nodes:
			if node.tier != newest or profile.unlocks.has(node.id):
				continue
			var pays: bool = (
				UpgradeRules.verdict(profile, content, tree, node) == UpgradeRules.Verdict.OK
			)
			if best == null or (pays and not can_pay) or (pays == can_pay and node.bits < best.bits):
				best = node
				can_pay = pays
	return best
