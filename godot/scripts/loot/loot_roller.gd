class_name LootRoller
extends RefCounted
## Rolls loot tables (DESIGN §9, Draft 17), scene-free and seeded: one seed
## and one sequence of rolls give the same drops on every platform. Quality
## (0-100: the threat rank's, plus the hulk's difficulty; Draft 40) blends each
## table's rarity weights from rarity_low towards rarity_high, and the rank's
## amount gives more bits and more items.

## Most items one roll can give, whatever the amount.
const MAX_PER_ROLL := 2.0
## Best parts given in place of a blueprint once there are none left to find.
const PARTS_FOR_BLUEPRINT := 2

## Items never rolled (blueprints already owned or dropped this raid; Draft
## 29: a blueprint is never a dupe). A tier left empty falls to the next.
var excluded: Dictionary[String, bool] = { }

## The best rarity a roll gives (the hulk's difficulty, Draft 41). A roll
## above it stays above it only `lucky_chance` of the time, else it drops to
## `top_tier`.
var top_tier: int = Rarity.PRISMATIC
var lucky_chance: float = 0.0

## Leans a container's parts towards its biome (Draft 109).
var biome_parts: BiomeParts

## Per table, the entries of each rarity (groups make tables long).
var _tiers: Dictionary[LootTableDef, Array] = { }
var _types: Dictionary[LootTableDef, LootTypes] = { }
var _catalog: ItemCatalog
var _rng := RandomNumberGenerator.new()


func _init(catalog: ItemCatalog, rng_seed: int) -> void:
	_catalog = catalog
	_rng.seed = rng_seed
	biome_parts = BiomeParts.new(catalog)


## Rolls `table` at `quality`. `amount` multiplies the bits and each roll's
## chance (past 1, a roll can give a second item). A "bits" entry
## adds to the drop's bits. `family` is the biome's part family for a
## container, "" for anything else. Returns an empty drop for a null table.
func roll(
	table: LootTableDef,
	quality: float,
	amount: float = 1.0,
	family: String = "",
) -> LootDrop:
	var drop := LootDrop.new()
	if table == null:
		return drop
	if _rng.randf() < table.bits_chance:
		drop.bits = roundi(_rng.randi_range(table.bits_min, table.bits_max) * amount)
	var weights: PackedFloat32Array = blend(table, quality)
	for k: int in table.rolls:
		var forced: bool = k == 0 and table.guaranteed >= 0
		for n: int in _times(table.roll_chance * amount, forced):
			_add_item(drop, table, weights, forced and n == 0, family)
	return drop


## How many items a roll of this chance gives: 1.5 is one or two, at most
## MAX_PER_ROLL, at least one if `forced`.
func _times(chance: float, forced: bool) -> int:
	var capped: float = minf(chance, MAX_PER_ROLL)
	var whole: int = floori(capped)
	var times: int = whole + (1 if _rng.randf() < capped - whole else 0)
	return maxi(times, 1) if forced else times


func _add_item(
	drop: LootDrop,
	table: LootTableDef,
	weights: PackedFloat32Array,
	forced: bool,
	family: String,
) -> void:
	var tier: int = _pick_tier(weights)
	if forced:
		tier = maxi(tier, table.guaranteed)
	var limit: int = _limit_for(tier)
	if not table.types.is_empty():
		_add_typed(drop, table, tier, limit, forced, family)
		return
	var entry: int = _pick_entry(table, mini(tier, limit), forced, limit)
	if entry < 0:
		return
	drop.lucky = drop.lucky or _tier_of(table.entry_items[entry]) > top_tier
	_give(drop, table, entry, family)


## Type first, then an entry of that type near `tier`.
func _add_typed(
	drop: LootDrop,
	table: LootTableDef,
	tier: int,
	limit: int,
	forced: bool,
	family: String,
) -> void:
	if not _types.has(table):
		_types[table] = LootTypes.new(table, _catalog)
	var sorted: LootTypes = _types[table]
	var type: String = sorted.pick(table.types, forced, _rng)
	if type.is_empty():
		return
	for candidate: int in _tier_order(mini(tier, limit), forced):
		if candidate > limit:
			continue
		var entry: int = _pick_weighted(table, sorted.entries[type][candidate])
		if entry >= 0:
			drop.lucky = drop.lucky or candidate > top_tier
			_give(drop, table, entry, family)
			_drop_blueprint_once(table.entry_items[entry], type)
			return
	if type == LootTypes.BLUEPRINT:
		var parts: PackedStringArray = LootTypes.best_parts(_catalog, limit)
		if not parts.is_empty():
			drop.add(parts[_rng.randi() % parts.size()], PARTS_FOR_BLUEPRINT)


## Excluded at once, so one drop with several rolls cannot hold it twice.
func _drop_blueprint_once(id: String, type: String) -> void:
	if type == LootTypes.BLUEPRINT:
		excluded[id] = true


func _give(drop: LootDrop, table: LootTableDef, entry: int, family: String) -> void:
	var id: String = biome_parts.swap(table.entry_items[entry], table, family, _rng)
	var count: int = _rng.randi_range(table.entry_min[entry], table.entry_max[entry])
	if id == GroundLoot.BITS:
		drop.bits += count
	else:
		drop.add(id, count)


## The best rarity this roll may give: the hulk's, or its own if it is lucky.
func _limit_for(tier: int) -> int:
	if tier > top_tier and _rng.randf() < lucky_chance:
		return tier
	return top_tier


## Rarity weights at `quality` (clamped to 0-100), blended per tier.
static func blend(table: LootTableDef, quality: float) -> PackedFloat32Array:
	var t: float = clampf(quality / ThreatMeter.FULL, 0.0, 1.0)
	var weights := PackedFloat32Array()
	weights.resize(Rarity.NAMES.size())
	for tier: int in weights.size():
		weights[tier] = lerpf(table.rarity_low[tier], table.rarity_high[tier], t)
	return weights


## Chance (0-1) that one item roll lands on `tier` or better (calculator, tests).
static func share_at_least(table: LootTableDef, quality: float, tier: int) -> float:
	var weights: PackedFloat32Array = blend(table, quality)
	var total: float = 0.0
	var above: float = 0.0
	for k: int in weights.size():
		total += weights[k]
		if k >= tier:
			above += weights[k]
	return above / total if total > 0.0 else 0.0


func _pick_tier(weights: PackedFloat32Array) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var pick: float = _rng.randf() * total
	for tier: int in weights.size():
		pick -= weights[tier]
		if pick < 0.0:
			return tier
	return 0


## An entry of `tier` by weight. If the table has none at that tier it tries
## lower tiers then higher (higher first for a guaranteed roll, so the
## guarantee holds), never past `limit`. Returns -1 if the table has no
## usable entries.
func _pick_entry(table: LootTableDef, tier: int, upward_first: bool, limit: int) -> int:
	var order: Array[int] = _tier_order(tier, upward_first)
	for candidate: int in order:
		if candidate > limit:
			continue
		var entry: int = _pick_in_tier(table, candidate)
		if entry >= 0:
			return entry
	return -1


static func _tier_order(tier: int, upward_first: bool) -> Array[int]:
	var down: Array[int] = []
	var up: Array[int] = []
	for t: int in range(tier, -1, -1):
		down.append(t)
	for t: int in range(tier + 1, Rarity.NAMES.size()):
		up.append(t)
	if upward_first:
		var order: Array[int] = [tier]
		order.append_array(up)
		order.append_array(down.slice(1))
		return order
	down.append_array(up)
	return down


func _pick_in_tier(table: LootTableDef, tier: int) -> int:
	return _pick_weighted(table, _entries_of(table, tier))


## One of `entries` by weight, leaving out excluded items; -1 if none is left.
func _pick_weighted(table: LootTableDef, entries: PackedInt32Array) -> int:
	var total: float = 0.0
	for k: int in entries:
		if not excluded.has(table.entry_items[k]):
			total += table.entry_weights[k]
	if total <= 0.0:
		return -1
	var pick: float = _rng.randf() * total
	for k: int in entries:
		if not excluded.has(table.entry_items[k]):
			pick -= table.entry_weights[k]
			if pick < 0.0:
				return k
	return -1


func _entries_of(table: LootTableDef, tier: int) -> PackedInt32Array:
	if not _tiers.has(table):
		var by_tier: Array[PackedInt32Array] = []
		by_tier.resize(Rarity.NAMES.size())
		for k: int in table.entry_items.size():
			var own: int = _tier_of(table.entry_items[k])
			if own >= 0 and own < by_tier.size():
				by_tier[own].append(k)
		_tiers[table] = by_tier
	return _tiers[table][tier]


func _tier_of(item_id: String) -> int:
	var def: ItemDef = _catalog.item(item_id)
	return def.tier if def != null else -1
