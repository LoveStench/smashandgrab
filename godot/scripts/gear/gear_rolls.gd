class_name GearRolls
extends RefCounted
## Gives new gear its random buffs (Draft 53). Which ones is random, seeded by
## the copy's uid, item and a per-save salt, so a reload shows the same piece;
## how big they are is fixed by rarity (GearRules).


## Rolls every piece of gear in `slots` that has no buffs yet.
static func fill(slots: Array[PodSlot], catalog: ItemCatalog, salt: int) -> void:
	for slot: PodSlot in slots:
		if slot == null:
			continue
		var item: ItemDef = catalog.item(slot.item_id)
		if item != null and item.kind == "gear" and slot.buffs.is_empty():
			slot.buffs = roll(item, catalog.gear, hash("%d|%d|%s" % [salt, slot.uid, item.id]))


static func roll(item: ItemDef, rules: GearRules, rng_seed: int) -> PackedStringArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var pool: PackedStringArray = rules.buffs_for(item)
	var picked := PackedStringArray()
	while picked.size() < rules.buff_count and not pool.is_empty():
		var at: int = rng.randi_range(0, pool.size() - 1)
		picked.append(pool[at])
		pool.remove_at(at)
	return picked
