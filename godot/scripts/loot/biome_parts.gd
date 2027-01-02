class_name BiomeParts
extends RefCounted
## Containers lean towards their biome's own family of parts (DESIGN §9, Draft
## 109). Only which part it is changes: how many, how rare and how often stay
## as the loot table rolled them, and precious parts are never swapped. Pure.

const PRECIOUS := "precious"

## Share of a container's parts that come from its biome's family.
var share: float = 0.0

## "family:tier" -> the part of that family.
var _parts: Dictionary[String, String] = { }
var _catalog: ItemCatalog


func _init(catalog: ItemCatalog) -> void:
	_catalog = catalog
	for def: ItemDef in catalog.items.values():
		if def.kind == LootTypes.COMPONENT and not def.trophy and not def.ritual_only:
			_parts["%s:%d" % [def.family, def.tier]] = def.id


## The part to give in place of `rolled`, one of `table`'s, in a `family` biome.
## "" for no family (creatures, nests) leaves it alone.
func swap(
	rolled: String,
	table: LootTableDef,
	family: String,
	rng: RandomNumberGenerator,
) -> String:
	var def: ItemDef = _catalog.item(rolled)
	if family.is_empty() or not _can_swap(def):
		return rolled
	var own: String = _parts.get("%s:%d" % [family, def.tier], "")
	if own.is_empty():
		return rolled
	if rng.randf() < share:
		return own
	return rolled if def.family != family else _other(rolled, table, def, rng)


func _can_swap(def: ItemDef) -> bool:
	return def != null and def.kind == LootTypes.COMPONENT and def.family != PRECIOUS


## One of the table's parts as rare as `def` from another family, by weight;
## `rolled` if it has none (a terminal only holds machine parts).
func _other(
	rolled: String,
	table: LootTableDef,
	def: ItemDef,
	rng: RandomNumberGenerator,
) -> String:
	var ids := PackedStringArray()
	var weights := PackedFloat32Array()
	for k: int in table.entry_items.size():
		var entry: ItemDef = _catalog.item(table.entry_items[k])
		if _can_swap(entry) and entry.tier == def.tier and entry.family != def.family:
			ids.append(entry.id)
			weights.append(table.entry_weights[k])
	return rolled if ids.is_empty() else ids[HulkTiles.pick(weights, rng.randf())]
