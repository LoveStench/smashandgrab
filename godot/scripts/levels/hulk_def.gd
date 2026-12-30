class_name HulkDef
extends RefCounted
## One hulk on offer (Stage 4 plan D6): its name, the biomes it blends, its
## size in slots, its difficulty and the seed its level is generated from.
## Draft 45: a hulk is a set of conditions, not a level. It stays on offer and
## each launch at it builds a new part of it (for_launch gives the seed).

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
## The big event hulk (Draft 44): lasts its window, never rerolled.
var is_event: bool = false
## The extra small hulk for gearing up (Draft 87): it holds no quest rooms and
## nothing done on it counts towards a quest.
var for_gear: bool = false
## The kind of ritual that called it (HulkSummon), or "".
var called_by: String = ""
## Seconds of air on this hulk; 0 means the raid's oxygen_seconds.
var air_seconds: float = 0.0
## The one prize it holds (PrizeDef id, Draft 68), or "".
var prize: String = ""
## What it is infested with (InfestationDef id, Draft 68), or "". Its
## difficulty already has it worked in.
var infestation: String = ""
## Which of the pictures for its biomes it has (0 to 1), the same every launch.
var picture_roll: float = 0.0
## Where it sat in the cannon's field, so the launch looks the same way.
var seen_at := Vector2.ZERO
## How large the cannon showed it as it fired, and that view's clock: the launch
## starts on the same picture.
var seen_zoom: float = 1.0
var seen_time: float = 0.0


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


## Whether a story quest in `biome` can be done here.
func holds_quest(biome: String) -> bool:
	return not for_gear and has_biome(biome)


## The same hulk with the level seed of launch number `launch` (Draft 45).
func for_launch(launch: int) -> HulkDef:
	var copy := HulkDef.make(name, biomes, Vector2i(width_slots, height_slots), difficulty, 1)
	copy.level_seed = hash([level_seed, launch]) & 0x7FFFFFFF
	if copy.level_seed == 0:
		copy.level_seed = 1
	copy.is_event = is_event
	copy.for_gear = for_gear
	copy.called_by = called_by
	copy.air_seconds = air_seconds
	copy.picture_roll = picture_roll
	copy.seen_at = seen_at
	copy.seen_zoom = seen_zoom
	copy.seen_time = seen_time
	copy.prize = prize
	copy.infestation = infestation
	return copy
