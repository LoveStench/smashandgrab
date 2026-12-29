class_name HulkSet
extends RefCounted
## The hulks on offer after each launch (DESIGN §8, Stage 4 plan D6): three
## small procgen hulks, each blending 2-3 biomes, that together cover every
## implemented biome (and so every active quest's biome, which must be
## implemented). Sizes come from the generator numbers; difficulties are
## rolled by the ritual level's odds (Draft 59). HulkOffer adds the big event
## hulk and the hulks rituals called. Pure and seeded.

const COUNT := 3
const MIN_BIOMES := 2
const MAX_BIOMES := 3


## Three hulks from `offer_seed`. Biomes are dealt round the hulks in a
## shuffled order (so all are covered), then each hulk is topped up to two
## or three distinct biomes. No `odds`: every difficulty is as likely.
static func offer(content: LevelContent, offer_seed: int, odds: Dictionary = { }) -> Array[HulkDef]:
	var rng := RandomNumberGenerator.new()
	rng.seed = offer_seed
	var all: PackedStringArray = content.implemented_biomes()
	var dealt: Array[PackedStringArray] = _deal(rng, all)
	var names: PackedStringArray = _names(rng, content.gen.hulk_names)
	var hulks: Array[HulkDef] = []
	for k: int in COUNT:
		var difficulty: DifficultyDef = DifficultyDef.pick(content.difficulties, rng, odds)
		var hulk: HulkDef = _hulk(rng, content.gen, names[k], dealt[k], difficulty)
		hulk.picture_roll = rng.randf()
		hulks.append(hulk)
	return hulks


## The hulk a ritual called; the ritual already settled its difficulty and
## biomes.
static func summoned(content: LevelContent, summon: HulkSummon) -> HulkDef:
	var rng := RandomNumberGenerator.new()
	rng.seed = summon.seed_value
	var hulk: HulkDef = _hulk(
		rng,
		content.gen,
		_names(rng, content.gen.hulk_names)[0],
		summon.biomes,
		DifficultyDef.find(content.difficulties, summon.difficulty),
	)
	hulk.picture_roll = rng.randf()
	hulk.called_by = summon.by
	return hulk


## The extra hulk for gearing up: two or three biomes of its own, and a name
## none of `taken` has.
static func for_gear(
	content: LevelContent,
	seed_value: int,
	odds: Dictionary,
	taken: Array[HulkDef],
) -> HulkDef:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var used := PackedStringArray()
	for hulk: HulkDef in taken:
		used.append(hulk.name)
	var name_now: String = "Hulk %d" % (taken.size() + 1)
	for each: String in _shuffled(rng, content.gen.hulk_names):
		if not used.has(each):
			name_now = each
			break
	var all: PackedStringArray = _shuffled(rng, content.implemented_biomes())
	var biomes: PackedStringArray = all.slice(0, rng.randi_range(MIN_BIOMES, MAX_BIOMES))
	var difficulty: DifficultyDef = DifficultyDef.pick(content.difficulties, rng, odds)
	var made: HulkDef = _hulk(rng, content.gen, name_now, biomes, difficulty)
	made.picture_roll = rng.randf()
	made.for_gear = true
	return made


static func _deal(rng: RandomNumberGenerator, all: PackedStringArray) -> Array[PackedStringArray]:
	var order: PackedStringArray = _shuffled(rng, all)
	var dealt: Array[PackedStringArray] = []
	for k: int in COUNT:
		dealt.append(PackedStringArray())
	for k: int in order.size():
		dealt[k % COUNT].append(order[k])
	for k: int in COUNT:
		var want: int = mini(rng.randi_range(MIN_BIOMES, MAX_BIOMES), all.size())
		for biome: String in _shuffled(rng, all):
			if dealt[k].size() >= want:
				break
			if not dealt[k].has(biome):
				dealt[k].append(biome)
	return dealt


static func _hulk(
	rng: RandomNumberGenerator,
	gen: GenDef,
	hulk_name: String,
	biomes: PackedStringArray,
	difficulty: DifficultyDef,
) -> HulkDef:
	var size := Vector2i(
		rng.randi_range(gen.hulk_width_min, gen.hulk_width_max),
		rng.randi_range(gen.hulk_height_min, gen.hulk_height_max),
	)
	return HulkDef.make(hulk_name, biomes, size, difficulty, rng.randi_range(1, 2147483646))


## COUNT distinct names from the list (numbered if it runs short).
static func _names(rng: RandomNumberGenerator, names: PackedStringArray) -> PackedStringArray:
	var picked: PackedStringArray = _shuffled(rng, names)
	for k: int in range(picked.size(), COUNT):
		picked.append("Hulk %d" % (k + 1))
	return picked.slice(0, COUNT)


static func _shuffled(rng: RandomNumberGenerator, items: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = items.duplicate()
	for i: int in range(out.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: String = out[i]
		out[i] = out[j]
		out[j] = held
	return out


## Implemented biomes no hulk in `hulks` has (empty when the offer is fair).
static func missing_biomes(content: LevelContent, hulks: Array[HulkDef]) -> PackedStringArray:
	var missing := PackedStringArray()
	for biome: String in content.implemented_biomes():
		if not hulks.any(
			func(h: HulkDef) -> bool:
				return h.has_biome(biome),
		):
			missing.append(biome)
	return missing
