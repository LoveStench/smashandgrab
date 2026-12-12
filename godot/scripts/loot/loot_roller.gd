class_name LootRoller
extends RefCounted
## Rolls loot tables (DESIGN §9, Draft 17), scene-free and seeded: one seed
## and one sequence of rolls give the same drops on every platform. Threat
## (0-100) blends each table's rarity weights from rarity_low towards
## rarity_high, so pushing the meter gives better drops, not more of them.

## Items never rolled (blueprints already owned or dropped this raid; Draft
## 29: a blueprint is never a dupe). A tier left empty falls to the next.
var excluded: Dictionary[String, bool] = { }

var _catalog: ItemCatalog
var _rng := RandomNumberGenerator.new()


func _init(catalog: ItemCatalog, rng_seed: int) -> void:
	_catalog = catalog
	_rng.seed = rng_seed


## Rolls `table` at `threat`. `style` (the style rank's scale) multiplies the
## bits and each roll's chance. Returns an empty drop for a null table.
func roll(table: LootTableDef, threat: float, style: float = 1.0) -> LootDrop:
	var drop := LootDrop.new()
	if table == null:
		return drop
	if _rng.randf() < table.bits_chance:
		drop.bits = roundi(_rng.randi_range(table.bits_min, table.bits_max) * style)
	var weights: PackedFloat32Array = blend(table, threat)
	for k: int in table.rolls:
		var forced: bool = k == 0 and table.guaranteed >= 0
		if not forced and _rng.randf() >= table.roll_chance * style:
			continue
		var tier: int = _pick_tier(weights)
		if forced:
			tier = maxi(tier, table.guaranteed)
		var entry: int = _pick_entry(table, tier, forced)
		if entry >= 0:
			drop.add(
				table.entry_items[entry],
				_rng.randi_range(table.entry_min[entry], table.entry_max[entry]),
			)
	return drop


## Rarity weights at `threat` (clamped to 0-100), blended per tier.
static func blend(table: LootTableDef, threat: float) -> PackedFloat32Array:
	var t: float = clampf(threat / ThreatMeter.FULL, 0.0, 1.0)
	var weights := PackedFloat32Array()
	weights.resize(Rarity.NAMES.size())
	for tier: int in weights.size():
		weights[tier] = lerpf(table.rarity_low[tier], table.rarity_high[tier], t)
	return weights


## Chance (0-1) that one item roll lands on `tier` or better (calculator, tests).
static func share_at_least(table: LootTableDef, threat: float, tier: int) -> float:
	var weights: PackedFloat32Array = blend(table, threat)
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
## guarantee holds). Returns -1 if the table has no usable entries.
func _pick_entry(table: LootTableDef, tier: int, upward_first: bool) -> int:
	var order: Array[int] = _tier_order(tier, upward_first)
	for candidate: int in order:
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
	var total: float = 0.0
	for k: int in table.entry_items.size():
		if _tier_of(table.entry_items[k]) == tier and not excluded.has(table.entry_items[k]):
			total += table.entry_weights[k]
	if total <= 0.0:
		return -1
	var pick: float = _rng.randf() * total
	for k: int in table.entry_items.size():
		if _tier_of(table.entry_items[k]) == tier and not excluded.has(table.entry_items[k]):
			pick -= table.entry_weights[k]
			if pick < 0.0:
				return k
	return -1


func _tier_of(item_id: String) -> int:
	var def: ItemDef = _catalog.item(item_id)
	return def.tier if def != null else -1
