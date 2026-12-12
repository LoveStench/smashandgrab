class_name HulkDef
extends RefCounted
## One hulk on offer (Stage 4 plan D6): its name, the biomes it blends, its
## size in slots, its difficulty and the seed its level is generated from.
## Procgen hulks always reset: the same hulk generates the same level.

var name: String = ""
var biomes := PackedStringArray()
var width_slots: int = 6
var height_slots: int = 5
## Enemies, arrival rate and loot (DESIGN §5, Draft 40).
var difficulty := DifficultyDef.new()
## The difficulty's 0-100 budget for nests, sleepers, packs and the entry.
var danger: int:
	get:
		return difficulty.danger
var level_seed: int = 1


static func make(
	hulk_name: String,
	hulk_biomes: PackedStringArray,
	size: Vector2i,
	hulk_difficulty: DifficultyDef,
	seed_value: int,
) -> HulkDef:
	var hulk := HulkDef.new()
	hulk.name = hulk_name
	hulk.biomes = hulk_biomes
	hulk.width_slots = size.x
	hulk.height_slots = size.y
	hulk.difficulty = hulk_difficulty
	hulk.level_seed = seed_value
	return hulk


func has_biome(biome: String) -> bool:
	return biomes.has(biome)
