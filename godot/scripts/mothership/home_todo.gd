class_name HomeTodo
extends RefCounted
## What can be finished now, on the MOTHERSHIP (Drafts 67 and 69), the best first:
## a new player's first job, the work that follows a hand-in, hand-ins, what is tracked, putting on what was just
## made, a gap a death left, upgrades you can pay for, and spare parts to sell.
## Only offers; ShipHub does them. Pure.

enum Kind {
	SEE,
	TAKE,
	TAKEN,
	HAND_IN,
	CRAFT,
	PUT_ON,
	BUY,
	SELL,
}

const MOST := 4


class Row:
	extends RefCounted
	var kind: Kind = Kind.SELL
	## An item's, upgrade's or quest's id, and whose it is.
	var id: String = ""
	var npc: String = ""
	var title: String = ""
	var why: String = ""
	var button: String = ""


var profile: Profile
var catalog: ItemCatalog
var content: ProgressionContent
var upgrades: Upgrades
var shop_def: ShopDef
var news: CrewNews
## What was done on this screen: who took a hand-in and which quest was taken
## from them after, and what was crafted.
var handed_to: String = ""
var taken: String = ""
var made: String = ""
var died: bool = false


func _init(
	for_profile: Profile,
	item_catalog: ItemCatalog,
	progression: ProgressionContent,
	quests: Dictionary[String, QuestDef],
	shops: ShopDef,
) -> void:
	profile = for_profile
	catalog = item_catalog
	content = progression
	shop_def = shops
	news = CrewNews.new(profile, catalog, content, quests)


func rows() -> Array[Row]:
	upgrades = Upgrades.of(profile, content)
	var found: Array[Row] = []
	_add_first_work(found)
	_add_next_work(found)
	_add_hand_ins(found)
	_add_tracked(found)
	_add_put_on(found)
	if died:
		_add_gap(found)
	_add_upgrades(found)
	_add_spares(found)
	return found.slice(0, MOST)


## Part id -> how many nothing needs.
func spares() -> Dictionary[String, int]:
	return PartNeeds.of(profile, catalog, content).spares(profile.stash)


## Before the first raid: where to begin.
func _add_first_work(found: Array[Row]) -> void:
	if profile.runs > 0 or not news.has_offer(CrewNews.GIDEON):
		return
	var story: QuestDef = news.story_of(CrewNews.GIDEON)
	var why: String = "Gideon has a job for you"
	_add(found, Kind.SEE, story.id, CrewNews.GIDEON, story.name, why, "SEE IT")


func _add_next_work(found: Array[Row]) -> void:
	if handed_to.is_empty():
		return
	# Whoever was paid has work first, then anyone.
	for npc: String in PackedStringArray([handed_to]) + news.npcs():
		var side: SideQuestDef = news.side_of(npc)
		if side == null:
			continue
		if side.id == taken:
			var held: int = SideQuestRules.progress(profile, side)
			var so_far: String = "Yours. %d of %d so far" % [held, side.objective.count]
			_add(found, Kind.TAKEN, side.id, npc, side.name, so_far, "TAKEN")
			return
		if taken.is_empty() and news.has_offer(npc):
			_add(found, Kind.TAKE, side.id, npc, side.name, side.text, "TAKE IT")
			return


func _add_hand_ins(found: Array[Row]) -> void:
	for npc: String in news.npcs():
		if not news.can_hand_in(npc):
			continue
		var story: QuestDef = news.story_of(npc)
		if story != null and QuestRules.can_hand_in(profile, story):
			var why: String = "Pays %s" % QuestRules.reward_words(story, catalog)
			_add(found, Kind.HAND_IN, story.id, npc, story.name, why, "HAND IN")
			continue
		var side: SideQuestDef = news.side_of(npc)
		var pays: String = SideQuestRules.reward_words(side, catalog)
		_add(found, Kind.HAND_IN, side.id, npc, side.name, "Done. " + pays, "HAND IN")


func _add_tracked(found: Array[Row]) -> void:
	var tracked: Tracking = Tracking.of(profile, catalog, content)
	if tracked == null or not tracked.is_recipe() or not _can_craft(tracked.item):
		return
	var why: String = "You track it and have every part"
	_add(found, Kind.CRAFT, tracked.id, "", tracked.title, why, "CRAFT")


func _add_put_on(found: Array[Row]) -> void:
	if made.is_empty() or profile.stash.count_of(made) == 0:
		return
	if LoadoutEdit.place_for(profile, made, catalog, upgrades) == null:
		return
	var why: String = "Made. It is in the stash"
	_add(found, Kind.PUT_ON, made, "", catalog.item(made).name, why, "PUT ON")


## After a death: one thing you can make for a place with nothing in it and
## nothing in the stash to put there. A gun first.
func _add_gap(found: Array[Row]) -> void:
	var known: Array[ItemDef] = BenchRules.craftable(profile, catalog)
	known.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			return a.id < b.id if a.tier == b.tier else a.tier > b.tier,
	)
	var places: Array[LoadoutPlace] = [LoadoutPlace.gun(0)]
	for index: int in GearRules.PIECES.size():
		places.append(LoadoutPlace.gear(index))
	for place: LoadoutPlace in places:
		if LoadoutEdit.held(profile, place) != null:
			continue
		if not LoadoutEdit.choices(profile, place, catalog).is_empty():
			continue
		for item: ItemDef in known:
			var thing: PodSlot = PodSlot.make(0, item.id, 1)
			if LoadoutEdit.accepts(profile, place, thing, catalog) and _can_craft(item):
				var why: String = "You can make one now, to fill a gap"
				_add(found, Kind.CRAFT, item.id, "", item.name, why, "CRAFT")
				return


func _add_upgrades(found: Array[Row]) -> void:
	for tree: TreeDef in content.trees:
		if not UpgradeRules.can_buy_next(profile, content, tree):
			continue
		var node: UpgradeNode = UpgradeRules.next_node(profile, tree)
		var why: String = "%s bits, and you have the parts" % MothershipScreen.group(node.bits)
		_add(found, Kind.BUY, node.id, tree.npc, node.name, why, "BUY")


func _add_spares(found: Array[Row]) -> void:
	var spare: Dictionary[String, int] = spares()
	if spare.is_empty():
		return
	var count: int = 0
	for id: String in spare:
		count += spare[id]
	var title: String = "%d spare part%s" % [count, "" if count == 1 else "s"]
	var pays: int = ShopRules.worth(shop_def, catalog, spare)
	var why: String = "Nothing needs them"
	_add(found, Kind.SELL, "", "", title, why, "SELL +%s" % MothershipScreen.group(pays))


func _can_craft(item: ItemDef) -> bool:
	return upgrades.has("bench") and BenchRules.can_craft(profile, item, catalog)


static func _add(
	found: Array[Row],
	kind: Kind,
	id: String,
	npc: String,
	title: String,
	why: String,
	button: String,
) -> void:
	var row := Row.new()
	row.kind = kind
	row.id = id
	row.npc = npc
	row.title = title
	row.why = why
	row.button = button
	found.append(row)
