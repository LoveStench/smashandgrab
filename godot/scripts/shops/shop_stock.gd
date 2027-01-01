class_name ShopStock
extends RefCounted
## What the shops' changing lots are (Draft 60). Each shop has three: a
## complete item, a part or a complete item, and an extra one. Lots are rare,
## with a small chance of epic; in one open shop of the four the extra one is a
## sure epic. The same seed always gives the same stock. Pure.

const LOTS := 3
const TIERS: Array[int] = [Rarity.RARE, Rarity.EPIC]
## The complete items a shop can deal in. Anything else (monster parts, hearts,
## story items, blueprints) has no category, so it is never for sale.
const CATEGORIES: Array[String] = [
	"gear",
	"implant",
	"metal_gun",
	"flesh_gun",
	"metal_mod",
	"flesh_mod",
]
## Chance that a lot which can be either is a part.
const PART_CHANCE := 0.5


## Item ids in the lots of every shop: npc -> LOTS ids. `open` are the shops
## the sure epic can be in, `effects` the upgrade effects owned.
static func roll(
	def: ShopDef,
	catalog: ItemCatalog,
	open: PackedStringArray,
	effects: Array[String],
	stock_seed: int,
) -> Dictionary[String, Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = stock_seed
	var epic_at: String = open[rng.randi_range(0, open.size() - 1)] if not open.is_empty() else ""
	var stock: Dictionary[String, Array] = { }
	for keeper: ShopKeeper in def.shops:
		var hidden: Array[String] = hidden_categories(keeper, effects)
		var ids: Array[String] = []
		for k: int in LOTS:
			var tier: int = Rarity.RARE
			if k == LOTS - 1:
				tier = Rarity.EPIC if keeper.npc == epic_at else Rarity.RARE
			elif rng.randf() < def.epic_chance:
				tier = Rarity.EPIC
			var id: String = _lot(keeper, catalog, tier, hidden, k > 0, ids, rng)
			if id.is_empty():
				# Every epic it has is out already.
				id = _lot(keeper, catalog, Rarity.RARE, hidden, k > 0, ids, rng)
			ids.append(id)
		stock[keeper.npc] = ids
	return stock


## What `keeper` does not stock yet, for want of an upgrade.
static func hidden_categories(keeper: ShopKeeper, effects: Array[String]) -> Array[String]:
	var hidden: Array[String] = []
	for category: String in keeper.locked:
		if not effects.has(str(keeper.locked[category])):
			hidden.append(category)
	return hidden


static func _lot(
	keeper: ShopKeeper,
	catalog: ItemCatalog,
	tier: int,
	hidden: Array[String],
	can_be_part: bool,
	taken: Array[String],
	rng: RandomNumberGenerator,
) -> String:
	var pools: Array = []
	if can_be_part and rng.randf() < PART_CHANCE:
		pools = [parts_for(keeper, catalog, tier)]
	else:
		for category: String in keeper.sells:
			if not hidden.has(category):
				pools.append(_of_category(catalog, category, tier))
	var id: String = _pick(pools, taken, rng)
	if not id.is_empty():
		return id
	# The kind it was to be is all out already: anything it may be will do.
	pools = [items_for(keeper, catalog, tier, hidden)]
	if can_be_part:
		pools.append(parts_for(keeper, catalog, tier))
	return _pick(pools, taken, rng)


## One id from a random pool, not one of `taken`; "" if there is none.
static func _pick(pools: Array, taken: Array[String], rng: RandomNumberGenerator) -> String:
	var left: Array = []
	for pool: Array in pools:
		var fresh: Array = pool.filter(
			func(id: String) -> bool:
				return not taken.has(id),
		)
		if not fresh.is_empty():
			left.append(fresh)
	if left.is_empty():
		return ""
	var picked: Array = left[rng.randi_range(0, left.size() - 1)]
	return picked[rng.randi_range(0, picked.size() - 1)]


static func parts_for(keeper: ShopKeeper, catalog: ItemCatalog, tier: int) -> Array[String]:
	var found: Array[String] = []
	for id: Variant in keeper.parts:
		var part: ItemDef = catalog.item(str(id))
		if part != null and part.tier == tier:
			found.append(part.id)
	return found


## Every complete item of `tier` the keeper deals in, less the hidden kinds.
static func items_for(
	keeper: ShopKeeper,
	catalog: ItemCatalog,
	tier: int,
	hidden: Array[String],
) -> Array[String]:
	var found: Array[String] = []
	for category: String in keeper.sells:
		if not hidden.has(category):
			found.append_array(_of_category(catalog, category, tier))
	return found


## Sorted, so the stock does not depend on the order files load in.
static func _of_category(catalog: ItemCatalog, category: String, tier: int) -> Array[String]:
	var found: Array[String] = []
	for item: ItemDef in catalog.items.values():
		if item.tier == tier and category_of(item, catalog) == category:
			found.append(item.id)
	found.sort()
	return found


## Which of CATEGORIES an item is, or "" for one no shop ever sells.
static func category_of(item: ItemDef, catalog: ItemCatalog) -> String:
	if item.ritual_only or item.trophy:
		return ""
	match item.kind:
		"gear":
			return "implant" if item.gear_slot == GearRules.IMPLANT else "gear"
		"weapon":
			return "flesh_gun" if catalog.gun(item.weapon).flesh else "metal_gun"
		"mod":
			return "flesh_mod" if _is_flesh_mod(catalog.mod(item.id), catalog) else "metal_mod"
	return ""


static func _is_flesh_mod(mod: ModDef, catalog: ItemCatalog) -> bool:
	if mod.fits == ModDef.METAL or mod.fits == ModDef.FLESH:
		return mod.fits == ModDef.FLESH
	var gun: ItemDef = catalog.item(mod.fits)
	return gun != null and catalog.gun(gun.weapon).flesh
