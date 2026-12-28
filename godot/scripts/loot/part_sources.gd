class_name PartSources
extends RefCounted
## Where a crafting part is found most (Draft 67), worked out from the loot
## tables so the words can never drift from the drops. Pure.

const NAMED := 2


## "nests and machines": the tables that drop the most of `item_id`, or "" if
## none does.
static func line(item_id: String, catalog: ItemCatalog) -> String:
	var best: PackedStringArray = tables_for(item_id, catalog).slice(0, NAMED)
	var names := PackedStringArray()
	for table_id: String in best:
		names.append(table_id.replace("_", " ") + "s")
	return " and ".join(names)


## The ids of the tables that drop it, the likeliest first.
static func tables_for(item_id: String, catalog: ItemCatalog) -> PackedStringArray:
	var chances: Dictionary[String, float] = { }
	for table: LootTableDef in catalog.tables.values():
		var chance: float = _chance(item_id, table, catalog)
		if chance > 0.0:
			chances[table.id] = chance
	var ids: Array[String] = chances.keys()
	ids.sort_custom(
		func(a: String, b: String) -> bool:
			return a < b if is_equal_approx(chances[a], chances[b]) else chances[a] > chances[b],
	)
	return PackedStringArray(ids)


## How many of it one break gives, near enough to put the tables in order: its
## share of the table's parts, times how often a roll is a part.
static func _chance(item_id: String, table: LootTableDef, catalog: ItemCatalog) -> float:
	var mine: float = 0.0
	var parts: float = 0.0
	for k: int in table.entry_items.size():
		var def: ItemDef = catalog.item(table.entry_items[k])
		if def == null or def.kind != "component":
			continue
		parts += table.entry_weights[k]
		if table.entry_items[k] == item_id:
			mine += table.entry_weights[k] * (table.entry_min[k] + table.entry_max[k]) * 0.5
	if mine <= 0.0:
		return 0.0
	var kinds: float = 0.0
	for weight: float in table.types.values():
		kinds += weight
	var part_share: float = table.types.get("component", 0.0) / kinds if kinds > 0.0 else 1.0
	return mine / parts * part_share * table.rolls * table.roll_chance
