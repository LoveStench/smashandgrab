class_name LootTypes
extends RefCounted
## Type-first loot (owner, Draft 56): a table's `types` say how often a roll is
## bits, a part, a gun and so on, before any rarity is rolled, so adding more
## guns never makes guns likelier. Sorts one table's entries by type and tier.

const BITS := "bits"
const BLUEPRINT := "blueprint"
const COMPONENT := "component"
const NAMES: Array[String] = [BITS, COMPONENT, "supply", "weapon", "gear", "implant", BLUEPRINT]

## Type -> per rarity tier, the indices of the table's entries.
var entries: Dictionary[String, Array] = { }


func _init(table: LootTableDef, catalog: ItemCatalog) -> void:
	for k: int in table.entry_items.size():
		var item: ItemDef = catalog.item(table.entry_items[k])
		if item == null:
			continue
		var type: String = of(item)
		if not entries.has(type):
			var tiers: Array[PackedInt32Array] = []
			tiers.resize(Rarity.NAMES.size())
			entries[type] = tiers
		var tier: int = tier_of(item, catalog)
		if tier < entries[type].size():
			entries[type][tier].append(k)


static func of(item: ItemDef) -> String:
	return BITS if item.id == BITS else ItemLook.category(item)


## The rarity a roll treats an item as: a blueprint counts as what it teaches
## (it still looks prismatic), so an Easy hulk can teach you a rare gun.
static func tier_of(item: ItemDef, catalog: ItemCatalog) -> int:
	var made: ItemDef = catalog.item(item.unlocks) if item.kind == BLUEPRINT else null
	return made.tier if made != null else item.tier


## A type by weight. Types this table has no items for are left out, and so
## are bits when the roll is `guaranteed` to give an item.
func pick(
	weights: Dictionary[String, float],
	guaranteed: bool,
	rng: RandomNumberGenerator,
) -> String:
	var usable: Dictionary[String, float] = { }
	var total: float = 0.0
	for type: String in weights:
		if entries.has(type) and not (guaranteed and type == BITS):
			usable[type] = weights[type]
			total += weights[type]
	var at: float = rng.randf() * total
	for type: String in usable:
		at -= usable[type]
		if at < 0.0:
			return type
	return ""


## Ids of the best parts there are at or under `limit`, sorted. One of these
## takes a blueprint's place once there are none left to find.
static func best_parts(catalog: ItemCatalog, limit: int) -> PackedStringArray:
	var best: int = -1
	var ids := PackedStringArray()
	for item: ItemDef in catalog.items.values():
		if item.kind != COMPONENT or item.tier > limit or item.tier < best:
			continue
		if item.tier > best:
			best = item.tier
			ids.clear()
		ids.append(item.id)
	ids.sort()
	return ids
