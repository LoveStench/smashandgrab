class_name ShopDef
extends RefCounted
## The four NPC shops' numbers from data/shops.json (Draft 60): how often the
## stock changes, the prices as multiples of an item's value (`recycle_bits`),
## and each keeper's shelf.

const SCHEMA := {
	"window_seconds": { "type": TYPE_INT, "min": 60.0, "max": 604800.0 },
	"part_rates": { "type": TYPE_DICTIONARY },
	"item_rates": { "type": TYPE_DICTIONARY },
	"sell_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"epic_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"repeat_delay": { "type": TYPE_FLOAT, "min": 0.05, "max": 5.0 },
	"repeat_interval": { "type": TYPE_FLOAT, "min": 0.05, "max": 5.0 },
	"shops": { "type": TYPE_ARRAY, "min_items": 1 },
}

var window_seconds: int = 1800
## A part, and a complete item, cost this many times their value: rarity ->
## times.
var part_rates: Dictionary = { "common": 5.0, "uncommon": 5.0, "rare": 10.0, "epic": 15.0 }
var item_rates: Dictionary = { "common": 8.0, "uncommon": 8.0, "rare": 12.0, "epic": 18.0 }
## What a shop pays, as a share of the value.
var sell_rate: float = 1.0
## Chance that a lot is epic instead of rare (the promised epic is on top).
var epic_chance: float = 0.1
## Holding BUY on a basic part buys again after `repeat_delay`, then every
## `repeat_interval` seconds.
var repeat_delay: float = 0.4
var repeat_interval: float = 0.15
var shops: Array[ShopKeeper] = []


static func from_dict(data: Dictionary) -> ShopDef:
	var def := ShopDef.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("shops")
	DataSchema.apply(def, plain)
	for entry: Variant in data.get("shops", []):
		if entry is Dictionary:
			def.shops.append(ShopKeeper.from_dict(entry))
	return def


func shop_of(npc: String) -> ShopKeeper:
	for keeper: ShopKeeper in shops:
		if keeper.npc == npc:
			return keeper
	return null


## How many times its value an item costs. A rarity with no rate of its own
## costs what the dearest one does.
func rate_of(item: ItemDef) -> float:
	var rates: Dictionary = part_rates if item.kind == "component" else item_rates
	return float(rates.get(item.rarity, rates.values().max()))


## Problems with the price lists and inside each keeper's entry.
static func cross_check(data: Dictionary, npcs: PackedStringArray) -> PackedStringArray:
	var problems := PackedStringArray()
	for list: String in ["part_rates", "item_rates"]:
		_check_rates(list, data.get(list, { "common": 1.0 }), problems)
	for entry: Variant in data.get("shops", []):
		if not entry is Dictionary:
			problems.append("a shop must be an object")
			continue
		var npc: String = str(entry.get("npc", ""))
		for problem: String in DataSchema.validate(entry, ShopKeeper.SCHEMA):
			problems.append("shop '%s': %s" % [npc, problem])
		if not npcs.has(npc):
			problems.append("shop '%s' has no npc file" % npc)
	return problems


static func _check_rates(list: String, rates: Variant, problems: PackedStringArray) -> void:
	if not rates is Dictionary or (rates as Dictionary).is_empty():
		problems.append("'%s' needs a rate for each rarity" % list)
		return
	for rarity: Variant in rates:
		if Rarity.index(str(rarity)) < 0:
			problems.append("'%s': '%s' is not a rarity" % [list, rarity])
		elif not (rates[rarity] is float or rates[rarity] is int) or float(rates[rarity]) < 1.0:
			problems.append("'%s': the rate for %s must be at least 1" % [list, rarity])


## Problems against the items (the lint): every shelf holds what it should,
## there are always enough rares to fill the lots and an epic to promise, and
## buying the parts of something to sell it never pays.
func check(catalog: ItemCatalog) -> PackedStringArray:
	var problems := PackedStringArray()
	for keeper: ShopKeeper in shops:
		_check_parts(keeper, catalog, problems)
		for tier: int in ShopStock.TIERS:
			var hidden: Array[String] = ShopStock.hidden_categories(keeper, [])
			var whole: int = ShopStock.items_for(keeper, catalog, tier, hidden).size()
			var found: int = whole + ShopStock.parts_for(keeper, catalog, tier).size()
			var needed: int = ShopStock.LOTS if tier == Rarity.RARE else 1
			if whole == 0 or found < needed:
				problems.append(
					"shop '%s' has %d %s lots to draw from (needs %d)"
					% [keeper.npc, found, Rarity.NAMES[tier], needed]
				)
	for item: ItemDef in catalog.items.values():
		var cost: int = 0
		for part: String in item.recipe:
			if catalog.item(part) != null:
				cost += ShopRules.price(self, catalog.item(part)) * int(item.recipe[part])
		if cost > 0 and cost <= ShopRules.sale_value(self, item, 1):
			problems.append("'%s' sells for more than its parts cost" % item.id)
	return problems


func _check_parts(keeper: ShopKeeper, catalog: ItemCatalog, problems: PackedStringArray) -> void:
	for id: Variant in keeper.basics + keeper.parts:
		var part: ItemDef = catalog.item(str(id))
		var basic: bool = keeper.basics.has(id)
		if part == null or part.kind != "component":
			problems.append("shop '%s': '%s' is not a part" % [keeper.npc, id])
		elif basic and part.tier > Rarity.UNCOMMON:
			problems.append("shop '%s': basic part '%s' is too rare" % [keeper.npc, id])
		elif not basic and not ShopStock.TIERS.has(part.tier):
			problems.append("shop '%s': part '%s' must be rare or epic" % [keeper.npc, id])
	for tier: int in ShopStock.TIERS:
		if ShopStock.parts_for(keeper, catalog, tier).is_empty():
			problems.append("shop '%s' has no %s part" % [keeper.npc, Rarity.NAMES[tier]])
