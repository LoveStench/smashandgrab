class_name StripWords
extends RefCounted
## What the strip in the LAUNCH BAY says about an item, about what you track and about
## your quest. Pure words from the profile; the strip shows them.

const NEW_WORK := "Gideon has a job for you, back on the ship."
const JUST_GO := "Or just launch. The kit is free and so is the ship."
const NOT_TRACKING := "Press TRACK on a recipe or an upgrade and it shows here."


## What an item is for, and what it brings: the ticket's two lines.
static func about(
	thing: PodSlot,
	screen: MothershipScreen,
	sort: PodSort,
	needs: PartNeeds,
) -> PackedStringArray:
	var item: ItemDef = screen.catalog.item(thing.item_id)
	if item.kind == "quest_story":
		if sort.freed.has(item.id):
			return PackedStringArray(["Its quest is done, so it is worth nothing.", item.flavour])
		return PackedStringArray(["Hand it in to whoever sent you for it.", item.flavour])
	var each: int = ShopRules.sale_value(screen.shop_def, item, 1)
	var pays: String = "Sells for %s." % MothershipScreen.group(each)
	match item.kind:
		"component":
			var spare: int = maxi(screen.profile.stash.count_of(item.id) - needs.keep(item.id), 0)
			pays = "Sells for %d each. %d to spare." % [each, spare]
			return PackedStringArray([needs.line(item.id), pays])
		"monster_part":
			var quest: String = needs.quest_line(item.id)
			return PackedStringArray(["Burn it in a ritual." if quest.is_empty() else quest, pays])
		"blueprint":
			var known: bool = BenchRules.knows(screen.profile, item.id, screen.catalog)
			var does: String = "You know it already." if known else "Mabel's bench can learn it."
			return PackedStringArray([does, pays])
	var effect: String = _plain(FitText.about(thing, null, screen.catalog))
	return PackedStringArray([effect, "%s %s" % [pays, item.flavour]])


static func _plain(text: String) -> String:
	return text.replace("\n", ", ")


## "Shotgun. Needs 1 volatile isotope: machines and glass lockers, or Lee sells
## one." `short` is the first part short of, "" when every part is there.
static func tracking(tracked: Tracking, short: String, screen: MothershipScreen) -> String:
	if tracked == null:
		return NOT_TRACKING
	if short.is_empty():
		return tracked.title + ". " + _nothing_short(tracked, screen)
	var gap: int = tracked.missing(screen.profile.stash)[short]
	var words: String = "%s. Needs %d %s: %s" % [
		tracked.title,
		gap,
		screen.catalog.item(short).name.to_lower(),
		PartSources.line(short, screen.catalog),
	]
	var seller: Array = screen.deeds.seller_of(short)
	if not seller.is_empty():
		words += ", or %s sells it" % GameData.npc(seller[0]).name.get_slice(" ", 0)
	return words + "."


static func _nothing_short(tracked: Tracking, screen: MothershipScreen) -> String:
	if tracked.is_ready(screen.profile, screen.catalog, screen.progression):
		return "You have every part."
	if tracked.is_recipe():
		return "You have every part, but Mabel's bench is not open yet."
	var verdict: UpgradeRules.Verdict = UpgradeRules.verdict(
		screen.profile,
		screen.progression,
		tracked.tree,
		tracked.node,
	)
	return "You have every part. " + ShipDeeds.refusal(verdict, tracked.node)


## Where your work stands, in a line.
static func quest(screen: MothershipScreen) -> String:
	var news: CrewNews = screen.deeds.crew_news()
	for npc: String in news.npcs():
		if news.can_hand_in(npc):
			return "%s has something to pay you for." % GameData.npc(npc).name
	for found: QuestDef in screen.content.active_quests():
		for hulk: HulkDef in screen.hulks():
			if hulk.has_biome(found.biome):
				return "%s. %s has it." % [found.name, hulk.name]
		return "%s." % found.name
	for side: SideQuestDef in SideQuestRules.accepted(screen.profile, screen.progression):
		var held: int = SideQuestRules.progress(screen.profile, side)
		return "%s, %d of %d. %s." % [side.name, held, side.objective.count, side.text]
	return "No work taken. The crew have some."
