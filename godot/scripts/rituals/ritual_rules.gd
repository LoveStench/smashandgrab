class_name RitualRules
extends RefCounted
## Doing rituals (DESIGN §5, Draft 59). A Minor ritual rerolls one small hulk
## inside the odds the ritual level already offers, leaning calmer or nastier.
## A Major ritual (and each Deepening after the fourth) replaces all three,
## guarantees one, and raises the ritual level for good. Each is one change to
## the profile, paid in monster parts from the stash; the caller autosaves
## after. Pure.

## How a Minor ritual leans.
const CALMER := -1
const ANY := 0
const NASTIER := 1
## Not a lean: it asks for the Scorpion, and takes black hearts.
const HUNTED := 2
## Biomes a summoned hulk blends.
const MIN_BIOMES := 2
const MAX_BIOMES := 3


static func can_do_minor(profile: Profile, def: RitualDef, content: ProgressionContent) -> bool:
	return _taught(profile, content) >= def.quests_for_minor


## Hearts have begun to drop: the last Major is done.
static func can_hunt(profile: Profile, def: RitualDef) -> bool:
	return profile.ritual_level >= def.last_major()


## The next Major is taught, counting the Deepenings' own lesson.
static func can_do_major(profile: Profile, def: RitualDef, content: ProgressionContent) -> bool:
	var next: int = profile.ritual_level + 1
	if next > def.max_level():
		return false
	var needed: int = def.quests_for_deepening if def.is_deep(next) else def.quests_for_major
	return _taught(profile, content) >= needed


## The next Major is taught and the stash holds the parts for it.
static func can_pay_major(
	profile: Profile,
	def: RitualDef,
	catalog: ItemCatalog,
	content: ProgressionContent,
) -> bool:
	if not can_do_major(profile, def, content):
		return false
	var next: int = profile.ritual_level + 1
	var found: int = 0
	for slot: PodSlot in profile.stash.slots:
		found += slot.count if fits_major(def, catalog.item(slot.item_id), next) else 0
	return found >= def.cost_at(next)


static func _taught(profile: Profile, content: ProgressionContent) -> int:
	return SideQuestRules.done_in_line(profile, content, RitualDef.KEEPER)


## Parts a Minor ritual takes, with `discount` off from the Spacers.
static func minor_cost(def: RitualDef, discount: int) -> int:
	return maxi(def.minor_cost - discount, 1)


## `odds` leaning calmer or nastier: each step up is `factor` times likelier
## (or less likely). Nothing is added or taken away, so it stays in the band.
static func tilted(odds: Dictionary, lean: int, factor: float) -> Dictionary:
	var out: Dictionary = { }
	var step: int = 0
	for id: String in odds:
		out[id] = float(odds[id]) * pow(factor, lean * step)
		step += 1
	return out


## `odds` as whole percentages that add up to 100 (largest remainder).
static func percents(odds: Dictionary) -> Dictionary:
	var total: float = 0.0
	for id: String in odds:
		total += float(odds[id])
	var out: Dictionary = { }
	var rest: Array[Array] = []
	var used: int = 0
	for id: String in odds:
		var share: float = float(odds[id]) / maxf(total, 0.0001) * 100.0
		out[id] = floori(share)
		used += int(out[id])
		rest.append([share - floorf(share), id])
	rest.sort_custom(
		func(a: Array, b: Array) -> bool:
			return a[0] > b[0],
	)
	for k: int in mini(100 - used, rest.size()):
		out[rest[k][1]] += 1
	return out


## The odds of the two hardest difficulties: the event hulk's (owner, Draft 59).
static func hardest_two(odds: Dictionary) -> Dictionary:
	var ids: Array = odds.keys().slice(-2)
	var out: Dictionary = { }
	for id: String in ids:
		out[id] = odds[id]
	return out


static func roll(odds: Dictionary, rng: RandomNumberGenerator) -> String:
	return DifficultyDef.roll_mix(odds, rng)


## `base` as the Deepenings up to `level` leave it: a changed copy, or `base`
## itself if none touch it. Every one is kept, the later ones on top.
static func deepened(def: RitualDef, base: DifficultyDef, level: int) -> DifficultyDef:
	var made: DifficultyDef = null
	for at: int in range(def.last_major() + 1, mini(level, def.max_level()) + 1):
		var changes: Dictionary = def.deepening_at(at).get("changes", { })
		if not changes.has(base.id):
			continue
		if made == null:
			made = base.copy()
		DataSchema.apply(made, changes[base.id])
	return made if made != null else base


## How many items `payment` (item id -> count) holds.
static func size_of(payment: Dictionary) -> int:
	var total: int = 0
	for id: String in payment:
		total += int(payment[id])
	return total


## True if `item` can go into a Minor ritual: any part but a heart.
static func fits_minor(item: ItemDef) -> bool:
	return item != null and item.kind == "monster_part" and not item.strain.is_empty()


## True if `item` can go into the ritual that reaches `level`.
static func fits_major(def: RitualDef, item: ItemDef, level: int) -> bool:
	if item == null:
		return false
	if def.is_deep(level):
		return item.id == def.heart
	return fits_minor(item) and item.rarity == str(def.major_at(level).get("rarity", ""))


## Rerolls small hulk `index` (0-2). False, and no change, if the payment is
## wrong or not in the stash.
static func minor(
	profile: Profile,
	def: RitualDef,
	catalog: ItemCatalog,
	biomes: PackedStringArray,
	index: int,
	lean: int,
	payment: Dictionary,
	cost: int,
) -> bool:
	if index < 0 or index >= HulkSet.COUNT or size_of(payment) != cost:
		return false
	for id: String in payment:
		if not fits_minor(catalog.item(id)):
			return false
	if not profile.stash.take_all(payment):
		return false
	var rng: RandomNumberGenerator = _begin(profile)
	var odds: Dictionary = tilted(def.odds_at(profile.ritual_level), lean, def.minor_tilt)
	profile.summons[index] = _summon(
		rng,
		roll(odds, rng),
		_steered(def, catalog, biomes, payment, rng),
		HulkSummon.MINOR,
	)
	return true


## Calls a hulk with the Scorpion on it in place of small hulk `index` (0-2): one of the
## two hardest difficulties, for hearts. False, and no change, if it cannot.
static func hunt(
	profile: Profile,
	def: RitualDef,
	catalog: ItemCatalog,
	biomes: PackedStringArray,
	index: int,
	payment: Dictionary,
) -> bool:
	if not can_hunt(profile, def) or index < 0 or index >= HulkSet.COUNT:
		return false
	if payment != { def.heart: def.hunt_cost } or not profile.stash.take_all(payment):
		return false
	var rng: RandomNumberGenerator = _begin(profile)
	profile.summons[index] = _summon(
		rng,
		roll(hardest_two(def.odds_at(profile.ritual_level)), rng),
		_steered(def, catalog, biomes, payment, rng),
		HulkSummon.HUNTED,
	)
	return true


## After a launch at the small hulk whose level seed is `launched`: one called for the
## Scorpion is used up, dead or alive. True if it was one.
static func spend_hunt(profile: Profile, content: LevelContent, launched: int) -> bool:
	for k: int in profile.summons.size():
		var summon: HulkSummon = profile.summons[k]
		if summon == null or summon.by != HulkSummon.HUNTED:
			continue
		if HulkSet.summoned(content, summon).level_seed == launched:
			profile.summons[k] = null
			return true
	return false


## Goes up a level for good: three new small hulks at the new odds, one of
## them the guaranteed one. A Deepening also gives its item and teaches its
## blueprint. The shops get new stock (ShopRules.advance sees it is gone).
## False, and no change, if the payment is wrong or short.
static func major(
	profile: Profile,
	def: RitualDef,
	catalog: ItemCatalog,
	biomes: PackedStringArray,
	payment: Dictionary,
) -> bool:
	var next: int = profile.ritual_level + 1
	if next > def.max_level() or size_of(payment) != def.cost_at(next):
		return false
	for id: String in payment:
		if not fits_major(def, catalog.item(id), next):
			return false
	if not profile.stash.take_all(payment):
		return false
	var rng: RandomNumberGenerator = _begin(profile)
	profile.ritual_level = next
	profile.part_misses = 0
	# The shops stock up again at once (Draft 60).
	profile.shop_lots.clear()
	var sure: int = rng.randi_range(0, HulkSet.COUNT - 1)
	for k: int in HulkSet.COUNT:
		var id: String = def.guarantee_at(next) if k == sure else roll(def.odds_at(next), rng)
		profile.summons[k] = _summon(
			rng,
			id,
			_steered(def, catalog, biomes, payment, rng),
			HulkSummon.MAJOR,
		)
	_reward(profile, str(def.deepening_at(next).get("reward", "")), catalog)
	return true


static func _begin(profile: Profile) -> RandomNumberGenerator:
	profile.rituals_done += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([profile.offer_seed, "ritual", profile.rituals_done])
	return rng


static func _summon(
	rng: RandomNumberGenerator,
	difficulty: String,
	biomes: PackedStringArray,
	by: String,
) -> HulkSummon:
	return HulkSummon.make(rng.randi_range(1, 2147483646), difficulty, biomes, by)


## Two or three of `biomes`, each part pulling towards its strain's.
static func _steered(
	def: RitualDef,
	catalog: ItemCatalog,
	biomes: PackedStringArray,
	payment: Dictionary,
	rng: RandomNumberGenerator,
) -> PackedStringArray:
	var weights: Dictionary = { }
	for biome: String in biomes:
		weights[biome] = 1.0
	for id: String in payment:
		var pulls: String = str(def.strains.get(catalog.item(id).strain, ""))
		if weights.has(pulls):
			weights[pulls] += def.steer_weight * int(payment[id])
	var picked := PackedStringArray()
	for k: int in mini(rng.randi_range(MIN_BIOMES, MAX_BIOMES), biomes.size()):
		var biome: String = DifficultyDef.roll_mix(weights, rng)
		picked.append(biome)
		weights.erase(biome)
	return picked


static func _reward(profile: Profile, item_id: String, catalog: ItemCatalog) -> void:
	var item: ItemDef = catalog.item(item_id)
	if item == null:
		return
	QuestRules.give_items(profile, { item_id: 1 }, catalog)
	profile.unlocks[BenchRules.PREFIX + item.blueprint] = 1


## After an extraction: the luck for what the next ritual needs goes up, or
## back to none if `kept` holds some.
static func note_extraction(
	profile: Profile,
	def: RitualDef,
	kept: Array[PodSlot],
	catalog: ItemCatalog,
) -> void:
	# Past the last Deepening it is still hearts you are after.
	var next: int = mini(profile.ritual_level + 1, def.max_level())
	for slot: PodSlot in kept:
		if fits_major(def, catalog.item(slot.item_id), next):
			profile.part_misses = 0
			return
	profile.part_misses += 1
