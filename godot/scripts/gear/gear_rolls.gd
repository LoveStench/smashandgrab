class_name GearRolls
extends RefCounted
## Gives new gear its two lines (Drafts 53 and 76): one stat line and one build
## line, or two stat lines on a hulk whose gear is plain. Which ones, and their
## grades, are random, seeded by the copy's uid, item and a per-save salt, so a
## reload shows the same piece. A third line is only ever inherited.


## Rolls every piece of gear in `slots` that has no lines yet.
static func fill(
	slots: Array[PodSlot],
	catalog: ItemCatalog,
	salt: int,
	plain: bool = false,
) -> void:
	for slot: PodSlot in slots:
		if slot == null:
			continue
		var item: ItemDef = catalog.item(slot.item_id)
		if item != null and item.kind == "gear" and slot.buffs.is_empty():
			roll(slot, item, catalog.gear, hash("%d|%d|%s" % [salt, slot.uid, item.id]), plain)


## Gives `slot` (a copy of `item`) fresh lines.
static func roll(
	slot: PodSlot,
	item: ItemDef,
	rules: GearRules,
	rng_seed: int,
	plain: bool = false,
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	slot.buffs.clear()
	slot.grades.clear()
	for line: int in rules.buff_count:
		var build: bool = line > 0 and not plain
		var pool: PackedStringArray = rules.buffs_for(item, build)
		for taken: String in slot.buffs:
			if pool.has(taken):
				pool.remove_at(pool.find(taken))
		if pool.is_empty():
			continue
		slot.buffs.append(pool[rng.randi_range(0, pool.size() - 1)])
		slot.grades.append(rng.rand_weighted(PackedFloat32Array(rules.grade_weights)))
