class_name HulkSummon
extends RefCounted
## One hulk a ritual called (Draft 59), as the save keeps it: the difficulty
## and biomes the ritual settled, and a seed for the rest (name, size, level).
## It holds its place among the small hulks until their clock runs out, or while it
## is `held` for a bounty (RitualMission) until you launch at it.

const MINOR := "minor"
const MAJOR := "major"
## A Minor ritual that asked for the Scorpion: it is always there, and the hulk is
## good for one launch.
const HUNTED := "hunted"

var seed_value: int = 1
var difficulty: String = ""
var biomes := PackedStringArray()
## Which kind of ritual called it.
var by: String = MINOR
## No clock sends it away, and the cannon fires at nothing else.
var held: bool = false


static func make(
	from_seed: int,
	difficulty_id: String,
	its_biomes: PackedStringArray,
	called_by: String,
) -> HulkSummon:
	var summon := HulkSummon.new()
	summon.seed_value = from_seed
	summon.difficulty = difficulty_id
	summon.biomes = its_biomes
	summon.by = called_by
	return summon


func to_dict() -> Dictionary:
	return {
		"seed": seed_value,
		"difficulty": difficulty,
		"biomes": Array(biomes),
		"by": by,
		"held": held,
	}


## The summon in `data`, or null if it is not one.
static func from_dict(data: Variant) -> HulkSummon:
	if not data is Dictionary or not data.get("biomes") is Array:
		return null
	var summon: HulkSummon = make(
		int(data.get("seed", 1)),
		str(data.get("difficulty", "")),
		PackedStringArray(data["biomes"]),
		str(data.get("by", MINOR)),
	)
	summon.held = data.get("held", false) == true
	return summon
