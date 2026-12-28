class_name ShopRules
extends RefCounted
## Buying from and selling to the NPC shops (Draft 60). The stock changes with
## each window of real time and at once after a Major ritual, and is kept in the
## profile, so a reload shows the same lots with the same ones sold. Each deal is
## one change to the profile; the caller autosaves after. Pure.

enum Deal {
	DONE,
	## Not enough bits.
	SHORT,
	## No room in the stash.
	FULL,
	## Sold already, or not something this shop sells.
	GONE,
}


## Rolls new stock if the window moved on (never back: a PC clock set back keeps
## the stock) or the profile has none. True if it did.
static func advance(
	profile: Profile,
	def: ShopDef,
	catalog: ItemCatalog,
	content: ProgressionContent,
	now: int,
) -> bool:
	var window: int = HulkOffer.window(now, def.window_seconds)
	if window <= profile.shop_window and _has_all(profile, def):
		return false
	profile.shop_window = maxi(window, profile.shop_window)
	profile.shop_lots = ShopStock.roll(
		def,
		catalog,
		open_shops(profile, def, content),
		_effects(profile, def, content),
		hash([profile.offer_seed, "shops", profile.shop_window, profile.ritual_level]),
	)
	return true


static func _has_all(profile: Profile, def: ShopDef) -> bool:
	return def.shops.all(
		func(keeper: ShopKeeper) -> bool:
			return profile.shop_lots.has(keeper.npc),
	)


static func _effects(profile: Profile, def: ShopDef, content: ProgressionContent) -> Array[String]:
	var owned: Upgrades = Upgrades.of(profile, content)
	var effects: Array[String] = []
	for keeper: ShopKeeper in def.shops:
		for effect: Variant in keeper.locked.values():
			if owned.has(str(effect)):
				effects.append(str(effect))
	return effects


static func is_open(profile: Profile, keeper: ShopKeeper, content: ProgressionContent) -> bool:
	return SideQuestRules.done_in_line(profile, content, keeper.npc) >= keeper.quests_to_open


static func open_shops(
	profile: Profile,
	def: ShopDef,
	content: ProgressionContent,
) -> PackedStringArray:
	var open := PackedStringArray()
	for keeper: ShopKeeper in def.shops:
		if is_open(profile, keeper, content):
			open.append(keeper.npc)
	return open


static func seconds_left(profile: Profile, def: ShopDef, now: int) -> int:
	return HulkOffer.seconds_left(now, profile.shop_window, def.window_seconds)


## The item in lot `index` of `npc`, or null once it is sold.
static func lot(profile: Profile, npc: String, index: int, catalog: ItemCatalog) -> ItemDef:
	var ids: Array = profile.shop_lots.get(npc, [])
	return catalog.item(str(ids[index])) if index >= 0 and index < ids.size() else null


## True while `npc` still has an epic on the shelf.
static func has_epic(profile: Profile, npc: String, catalog: ItemCatalog) -> bool:
	for k: int in ShopStock.LOTS:
		var item: ItemDef = lot(profile, npc, k, catalog)
		if item != null and item.tier == Rarity.EPIC:
			return true
	return false


static func price(def: ShopDef, item: ItemDef) -> int:
	return roundi(item.recycle_bits * def.rate_of(item))


## What any shop pays for `count` of an item.
static func sale_value(def: ShopDef, item: ItemDef, count: int) -> int:
	return roundi(item.recycle_bits * count * def.sell_rate)


## One basic part from the shelf, which never sells out.
static func buy_basic(
	profile: Profile,
	def: ShopDef,
	catalog: ItemCatalog,
	npc: String,
	item_id: String,
) -> Deal:
	var keeper: ShopKeeper = def.shop_of(npc)
	if keeper == null or not keeper.basics.has(item_id):
		return Deal.GONE
	return _buy(profile, def, catalog, catalog.item(item_id))


## Lot `index`, which is then gone until the stock changes.
static func buy_lot(
	profile: Profile,
	def: ShopDef,
	catalog: ItemCatalog,
	npc: String,
	index: int,
) -> Deal:
	var item: ItemDef = lot(profile, npc, index, catalog)
	if item == null:
		return Deal.GONE
	var deal: Deal = _buy(profile, def, catalog, item)
	if deal == Deal.DONE:
		profile.shop_lots[npc][index] = ""
	return deal


static func _buy(profile: Profile, def: ShopDef, catalog: ItemCatalog, item: ItemDef) -> Deal:
	var cost: int = price(def, item)
	if profile.bit_pool.bits < cost:
		return Deal.SHORT
	if not profile.stash.top_up(item.id, item.stack):
		if profile.stash.free_slots() <= 0:
			return Deal.FULL
		QuestRules.give_items(profile, { item.id: 1 }, catalog)
	profile.bit_pool.bits -= cost
	return Deal.DONE


## What selling `items` (item id -> count) would pay.
static func worth(def: ShopDef, catalog: ItemCatalog, items: Dictionary[String, int]) -> int:
	var total: int = 0
	for id: String in items:
		total += sale_value(def, catalog.item(id), items[id])
	return total


## Sells exactly `items` out of the stash (SELL SPARES). Returns the bits paid,
## or 0 (and no change) if any is short.
static func sell_items(
	profile: Profile,
	def: ShopDef,
	catalog: ItemCatalog,
	items: Dictionary[String, int],
) -> int:
	if items.is_empty() or not profile.stash.take_all(items):
		return 0
	var paid: int = worth(def, catalog, items)
	profile.bit_pool.add(paid)
	return paid


## Sells the slots picked in `sort` (PodSort.of_stash). Mods on a gun come off
## into the stash first. Returns the bits paid, or -1 (and no change) with no
## room for those mods.
static func sell(profile: Profile, sort: PodSort) -> int:
	var leaving: Array[PodSlot] = sort.selected_in(PodSort.POD).filter(
		func(slot: PodSlot) -> bool:
			return not sort.is_quest(slot),
	)
	var uids: Array[int] = []
	for slot: PodSlot in leaving:
		uids.append(slot.uid)
	if not ModRules.strip(profile, uids, leaving.size()):
		return -1
	sort.move(leaving, PodSort.RECYCLER)
	var paid: int = sort.recycle()
	sort.remove_recycled(profile.stash)
	profile.bit_pool.add(paid)
	return paid
