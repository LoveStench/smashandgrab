class_name ShipDeeds
extends RefCounted
## Everything the mothership's screens can do to the profile bar the kit itself
## (Draft 67): hand in, take work, craft, learn, buy, sell, track. The ship, the
## rooms and the LAUNCH BAY all go through here, so a deed has one rule, one sound and one
## line of news wherever its button is. Each returns whether it happened.

const DEALS := {
	ShopRules.Deal.SHORT: "Not enough bits.",
	ShopRules.Deal.FULL: "No room in the stash.",
	ShopRules.Deal.GONE: "That one is gone.",
}

var screen: MothershipScreen
## What a reroll comes up with.
var rng := RandomNumberGenerator.new()
## What the last deed did, or why it did not, for the screen to show.
var news: String = ""


func _init(owner_screen: MothershipScreen) -> void:
	screen = owner_screen


func news_of_deck() -> DeckNews:
	return DeckNews.new(screen.profile, screen.catalog, screen.progression, screen.content.quests)


func tracked() -> TrackList:
	return TrackList.of(screen.profile, screen.catalog, screen.progression)


func needs() -> PartNeeds:
	return PartNeeds.of(screen.profile, screen.catalog, screen.progression)


func spares() -> Dictionary[String, int]:
	return needs().spares(screen.profile.stash)


## Hands in whatever `npc` is waiting for: the story quest first.
func hand_in(npc: String) -> bool:
	var story: QuestDef = news_of_deck().story_of(npc)
	if story != null and QuestRules.hand_in(screen.profile, story, screen.catalog):
		screen.content.done_quests[story.id] = true
		return _did(&"quest_complete", "Handed in. %s" % _paid(story), true)
	var side: SideQuestDef = news_of_deck().side_of(npc)
	if side == null or not SideQuestRules.hand_in(screen.profile, side, screen.catalog):
		return _refused("Nothing to hand in yet.")
	var pays: String = SideQuestRules.reward_words(side, screen.catalog)
	return _did(&"quest_complete", "%s done. %s." % [side.name, pays], true)


func _paid(quest: QuestDef) -> String:
	var words: String = "Paid %s." % QuestRules.reward_words(quest, screen.catalog)
	return words if screen.profile.claims.is_empty() else words + " It waits for stash room."


## Takes the quest `npc` offers: the story quest's room is placed from now on.
func take_work(npc: String) -> bool:
	var story: QuestDef = news_of_deck().story_of(npc)
	if story != null and QuestRules.accept(screen.profile, story):
		screen.content.available_quests.erase(story.id)
		return _did(&"quest_accept", "Yours: %s." % story.name, false)
	var side: SideQuestDef = news_of_deck().side_of(npc)
	if side == null or not SideQuestRules.accept(screen.profile, side):
		return _refused("No work to take.")
	SideQuestRules.give_start(screen.profile, side, screen.catalog)
	if not side.gives_items.is_empty():
		return _did(&"quest_accept", "Yours: %s." % side.name, true)
	return _did(&"quest_accept", "Yours: %s." % side.name, false)


func learn(blueprint_id: String) -> bool:
	if not BenchRules.learn(screen.profile, blueprint_id, screen.catalog):
		return _refused("That one is known already.")
	var made: String = screen.catalog.item(screen.catalog.item(blueprint_id).unlocks).name
	return _did(&"blueprint_learn", "You can make %s now." % made, true)


func craft(item_id: String) -> bool:
	var item: ItemDef = screen.catalog.item(item_id)
	var waiting: int = screen.profile.claims.size()
	if (
		not screen.upgrades.has("bench")
		or not BenchRules.craft(screen.profile, item, screen.catalog)
	):
		return _refused("Not enough parts.")
	Tracking.done(screen.profile, item_id)
	SideQuestRules.count_craft(screen.profile, screen.progression)
	var kept: bool = screen.profile.claims.size() <= waiting
	var words: String = "%s made" if kept else "%s made. It waits for stash room"
	return _did(&"craft_done", words % item.name, true)


## Pays to reroll line `k` of `piece` and gives `shown` the new line, which goes on
## the piece only through take_line().
func reroll(piece: PodSlot, k: int, shown: Callable) -> bool:
	var line: GearLine = GearTuning.reroll(
		screen.profile,
		piece,
		k,
		screen.catalog,
		screen.progression.bench,
		rng,
	)
	if line == null:
		return _refused(DEALS[ShopRules.Deal.SHORT])
	shown.call(line)
	return _did(&"gear_reroll", "", false)


func take_line(piece: PodSlot, k: int, line: GearLine) -> bool:
	GearTuning.put_line(piece, k, line)
	return _did(&"gear_line_set", "", true)


## Uses `donor` up for its line `k`.
func inherit(piece: PodSlot, donor: PodSlot, k: int) -> bool:
	if not GearTuning.inherit(
		screen.profile,
		piece,
		donor,
		k,
		screen.catalog,
		screen.progression.bench,
	):
		return _refused(DEALS[ShopRules.Deal.SHORT])
	var used: String = screen.catalog.item(donor.item_id).name
	screen.settle_claims()
	return _did(&"gear_inherit", "%s used up" % used, true)


func lock_in(bay: int, piece: PodSlot) -> bool:
	if not Fabricator.lock_in(screen.profile, bay, piece.uid, screen.catalog):
		return _refused("It does not fit.")
	screen.settle_claims()
	var name: String = screen.catalog.item(piece.item_id).name
	return _did(&"rack_lock", "%s locked in" % name, true)


func take_out(bay: int) -> bool:
	if not Fabricator.take_out(screen.profile, bay):
		return _refused(DEALS[ShopRules.Deal.FULL])
	return _did(&"rack_lock", "In the stash", true)


## Copies the piece in each bay, straight onto you where nothing is worn.
func fabricate(bays: Array[int]) -> bool:
	var waiting: int = screen.profile.claims.size()
	var places: int = LoadoutEdit.gear_places(screen.catalog, screen.upgrades)
	if not Fabricator.make(screen.profile, bays, screen.catalog, screen.progression.bench, places):
		return _refused("Not enough parts or bits.")
	var words: String = "%d copies made" % bays.size() if bays.size() > 1 else "Copy made"
	if screen.profile.claims.size() > waiting:
		words += ". Some wait for stash room"
	return _did(&"gear_copy", words, true)


## Buys the upgrade `id`, whichever tree it is on.
func buy_upgrade(id: String) -> bool:
	for tree: TreeDef in screen.progression.trees:
		for node: UpgradeNode in tree.nodes:
			if node.id == id:
				return _buy(tree, node)
	return _refused("Nothing left to buy.")


func _buy(tree: TreeDef, node: UpgradeNode) -> bool:
	var result: UpgradeRules.Verdict = UpgradeRules.buy(
		screen.profile,
		screen.progression,
		tree,
		node,
	)
	if result != UpgradeRules.Verdict.OK:
		return _refused(refusal(result, node))
	Tracking.done(screen.profile, node.id)
	return _did(&"upgrade_buy", "%s: yours" % UpgradeLook.name_of(node), true)


static func refusal(result: UpgradeRules.Verdict, node: UpgradeNode) -> String:
	match result:
		UpgradeRules.Verdict.NO_BITS:
			return "%d bits needed." % node.bits
		UpgradeRules.Verdict.NO_PARTS:
			return "Not enough parts in the stash."
		UpgradeRules.Verdict.TIER_LOCKED:
			return "Tier %d is not open yet." % node.tier
	return "You have that one."


func buy_basic(npc: String, item_id: String) -> bool:
	return _dealt(
		ShopRules.buy_basic(screen.profile, screen.shop_def, screen.catalog, npc, item_id),
		item_id,
	)


func buy_lot(npc: String, index: int) -> bool:
	var item: ItemDef = ShopRules.lot(screen.profile, npc, index, screen.catalog)
	return _dealt(
		ShopRules.buy_lot(screen.profile, screen.shop_def, screen.catalog, npc, index),
		item.id if item != null else "",
	)


func _dealt(deal: ShopRules.Deal, item_id: String) -> bool:
	if deal != ShopRules.Deal.DONE:
		news = DEALS[deal]
		screen.say(news)
		screen.play(&"shop_refuse")
		return false
	return _did(&"shop_buy", "%s bought." % screen.catalog.item(item_id).name, true)


## Tracks a recipe or an upgrade, or stops.
func track(id: String) -> void:
	var on: bool = Tracking.toggle(screen.profile, id)
	screen.play(&"track_on" if on else &"ui_select")
	screen.changed(false)


## Sells the slots picked in `sort`.
func sell_picked(sort: PodSort) -> bool:
	if sort.selected_in(PodSort.POD).is_empty():
		return false
	var paid: int = ShopRules.sell(screen.profile, sort)
	if paid < 0:
		return _refused("No room for the mods on those guns. Free some stash first.")
	return _sold("Sold for %s bits." % MothershipScreen.group(paid) if paid > 0 else "Thrown out.")


## Every part nothing needs.
func sell_spares() -> bool:
	var paid: int = ShopRules.sell_items(screen.profile, screen.shop_def, screen.catalog, spares())
	if paid <= 0:
		return _refused("No spare parts.")
	return _sold("Spares sold for %s bits." % MothershipScreen.group(paid))


## The rows and the total for SaleBox.
func spare_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var spare: Dictionary[String, int] = spares()
	for id: String in spare:
		var item: ItemDef = screen.catalog.item(id)
		var pays: int = ShopRules.sale_value(screen.shop_def, item, spare[id])
		var what: String = "%d %s" % [spare[id], item.name]
		rows.append(PackedStringArray([what, MothershipScreen.group(pays)]))
	return rows


func spares_worth() -> int:
	return ShopRules.worth(screen.shop_def, screen.catalog, spares())


func _sold(words: String) -> bool:
	news = words
	screen.say(news)
	screen.play(&"shop_sell")
	screen.settle_claims()
	screen.changed(true)
	return true


func _did(cue: StringName, words: String, stash_moved: bool) -> bool:
	news = words
	if not news.is_empty():
		screen.say(news)
	screen.play(cue)
	screen.changed(stash_moved)
	return true


func _refused(why: String) -> bool:
	news = why
	screen.say(news)
	screen.play(&"kit_deny")
	return false
