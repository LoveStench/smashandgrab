class_name RunFacts
extends RefCounted
## What stays the same all run and quest objectives ask about: the hulk, the
## guns taken in and the pod.

var biomes := PackedStringArray()
## Ids of every difficulty no harder than this hulk's.
var difficulties := PackedStringArray()
## The best rarity tier among the guns taken in (-1 with none).
var gun_tier: int = -1
var pod_slots: int = 0
## The ritual that called the hulk ("" for none) and the save's ritual level.
var called_by: String = ""
var ritual_level: int = 0


static func of(
	hulk: HulkDef,
	all_difficulties: Array[DifficultyDef],
	kit: RunKit,
	catalog: ItemCatalog,
	slots: int,
) -> RunFacts:
	var facts := RunFacts.new()
	facts.pod_slots = slots
	facts.ritual_level = kit.ritual_level
	if hulk != null:
		facts.biomes = hulk.biomes
		facts.called_by = hulk.called_by
		for def: DifficultyDef in all_difficulties:
			if def.danger <= hulk.danger:
				facts.difficulties.append(def.id)
	for id: String in kit.taken():
		var gun: ItemDef = catalog.item(id)
		if gun != null:
			facts.gun_tier = maxi(facts.gun_tier, gun.tier)
	return facts
