class_name LootTableDef
extends RefCounted
## One loot table from data/loot/<id>.json (DESIGN §9, Draft 17). Bits roll
## on their own (every table must be able to drop them). Then `rolls` item
## rolls, each happening with `roll_chance`: a rarity is picked from weights
## blended between rarity_low (quality 0) and rarity_high (quality 100), then
## an entry of that rarity by weight. With `types` (every real table, Draft 56)
## the roll picks a type first and then an entry of that type (LootTypes).
## `guaranteed` makes the first roll
## always happen and be at least that rarity. A burst can be a fountain
## (Draft 19, N1): `burst_waves` releases the pieces in waves, flung
## `burst_speed_scale` times as far, and `burst_cue` plays with it.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"bits_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bits_min": { "type": TYPE_INT, "min": 0.0, "max": 10000.0 },
	"bits_max": { "type": TYPE_INT, "min": 0.0, "max": 10000.0 },
	"rolls": { "type": TYPE_INT, "min": 0.0, "max": 20.0 },
	"roll_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"guaranteed": { "type": TYPE_STRING, "values": Rarity.NAMES, "optional": true },
	"rarity_low": { "type": TYPE_DICTIONARY },
	"rarity_high": { "type": TYPE_DICTIONARY },
	"types": { "type": TYPE_DICTIONARY, "optional": true },
	"entries": { "type": TYPE_ARRAY, "min_items": 1 },
	"burst_waves": { "type": TYPE_INT, "min": 1.0, "max": 5.0, "optional": true },
	"burst_speed_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 3.0, "optional": true },
	"burst_cue": { "type": TYPE_STRING, "optional": true },
}
const ENTRY_FIELDS: Array[String] = ["item", "group", "weight", "min", "max"]
## An entry can name a group in place of an item: `weight` is then shared evenly
## by the group's items of each rarity, so a new gun never makes guns likelier.
const GROUPS: Array[String] = [
	"guns",
	"gear",
	"mods",
	"gun_blueprints",
	"gear_blueprints",
	"mod_blueprints",
]
## Item kind -> its group, and its blueprints' group.
const KIND_GROUPS := { "weapon": "guns", "gear": "gear", "mod": "mods" }
const PLAN_GROUPS := {
	"weapon": "gun_blueprints",
	"gear": "gear_blueprints",
	"mod": "mod_blueprints",
}

var id: String = ""
var bits_chance: float = 1.0
var bits_min: int = 1
var bits_max: int = 1
var rolls: int = 1
var roll_chance: float = 1.0
## Tier index of the guaranteed first roll, or -1.
var guaranteed: int = -1
## Weight per rarity tier (Rarity.NAMES order) at quality 0 and 100.
var rarity_low := PackedFloat32Array()
var rarity_high := PackedFloat32Array()
## Type (LootTypes.NAMES) -> its weight; empty for a plain rarity-first table.
var types: Dictionary[String, float] = { }
var entry_items := PackedStringArray()
var entry_weights := PackedFloat32Array()
var entry_min := PackedInt32Array()
var entry_max := PackedInt32Array()
## Waves the burst comes out in (1 = all at once), its bounce speed factor,
## and an extra cue played where it bursts ("" for none).
var burst_waves: int = 1
## Group -> its weight, until expand_groups() turns them into entries.
var groups: Dictionary[String, float] = { }
var burst_speed_scale: float = 1.0
var burst_cue: StringName = &""


static func from_dict(data: Dictionary) -> LootTableDef:
	var def := LootTableDef.new()
	def.id = data.get("id", "")
	def.bits_chance = float(data.get("bits_chance", 0.0))
	def.bits_min = int(data.get("bits_min", 0))
	def.bits_max = int(data.get("bits_max", 0))
	def.rolls = int(data.get("rolls", 0))
	def.roll_chance = float(data.get("roll_chance", 0.0))
	def.guaranteed = Rarity.index(data.get("guaranteed", ""))
	def.rarity_low = _weights(data.get("rarity_low", { }))
	def.rarity_high = _weights(data.get("rarity_high", { }))
	var by_type: Dictionary = data.get("types", { })
	for type: String in by_type:
		def.types[type] = float(by_type[type])
	def.burst_waves = maxi(int(data.get("burst_waves", 1)), 1)
	def.burst_speed_scale = maxf(float(data.get("burst_speed_scale", 1.0)), 1.0)
	def.burst_cue = StringName(str(data.get("burst_cue", "")))
	for entry: Variant in data.get("entries", []):
		if typeof(entry) == TYPE_DICTIONARY and entry.has("group"):
			def.groups[str(entry["group"])] = float(entry.get("weight", 0.0))
		elif typeof(entry) == TYPE_DICTIONARY:
			def.entry_items.append(str(entry.get("item", "")))
			def.entry_weights.append(float(entry.get("weight", 0.0)))
			def.entry_min.append(int(entry.get("min", 1)))
			def.entry_max.append(int(entry.get("max", 1)))
	return def


## Replaces each group with one entry per item in it, except `never_found` (the
## freebie gun, which only ever comes from the kit).
func expand_groups(items: Dictionary[String, ItemDef], never_found: String = "") -> void:
	for group: String in groups:
		var by_tier: Dictionary[int, PackedStringArray] = { }
		for item: ItemDef in items.values():
			if item.id != never_found and group_of(item, items) == group:
				var ids: PackedStringArray = by_tier.get(item.tier, PackedStringArray())
				ids.append(item.id)
				by_tier[item.tier] = ids
		for tier: int in by_tier:
			for item_id: String in by_tier[tier]:
				entry_items.append(item_id)
				entry_weights.append(groups[group] / by_tier[tier].size())
				entry_min.append(1)
				entry_max.append(1)
	groups.clear()


## The group an item belongs to, or "". Found-only guns are listed by hand.
static func group_of(item: ItemDef, items: Dictionary[String, ItemDef]) -> String:
	if item.ritual_only or item.trophy:
		return ""
	if item.is_craftable_kind():
		if item.is_found_only():
			return ""
		return KIND_GROUPS[item.kind]
	if item.kind != "blueprint" or not items.has(item.unlocks):
		return ""
	return PLAN_GROUPS.get(items[item.unlocks].kind, "")


static func _weights(by_name: Dictionary) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	weights.resize(Rarity.NAMES.size())
	for tier: int in Rarity.NAMES.size():
		weights[tier] = maxf(float(by_name.get(Rarity.NAMES[tier], 0.0)), 0.0)
	return weights


## Rules the schema cannot express, for one file; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(data.get("bits_chance", 0.0)) <= 0.0 or int(data.get("bits_max", 0)) < 1:
		problems.append(
			"every loot table must be able to drop bits (bits_chance and bits_max above 0)"
		)
	if int(data.get("bits_max", 0)) < int(data.get("bits_min", 0)):
		problems.append("bits_max must be at least bits_min")
	for field: String in ["rarity_low", "rarity_high"]:
		_check_weights(field, data.get(field, { }), problems)
	_check_types(data.get("types", { }), problems)
	var entries: Variant = data.get("entries", [])
	if typeof(entries) == TYPE_ARRAY:
		for k: int in (entries as Array).size():
			_check_entry(k, entries[k], problems)
	return problems


static func _check_types(types: Variant, problems: PackedStringArray) -> void:
	if typeof(types) != TYPE_DICTIONARY or (types as Dictionary).is_empty():
		return
	for type: Variant in types:
		if not LootTypes.NAMES.has(type):
			problems.append("types: '%s' must be one of %s" % [type, ", ".join(LootTypes.NAMES)])
		elif typeof(types[type]) != TYPE_FLOAT or float(types[type]) <= 0.0:
			problems.append("types: weight for '%s' must be a number above 0" % type)


static func _check_weights(field: String, weights: Variant, problems: PackedStringArray) -> void:
	if typeof(weights) != TYPE_DICTIONARY:
		return
	var total: float = 0.0
	for tier_name: Variant in weights:
		if Rarity.index(str(tier_name)) < 0:
			problems.append("%s: unknown rarity '%s'" % [field, tier_name])
		elif typeof(weights[tier_name]) != TYPE_FLOAT or float(weights[tier_name]) < 0.0:
			problems.append(
				"%s: weight for '%s' must be a number of at least 0" % [field, tier_name]
			)
		else:
			total += float(weights[tier_name])
	if total <= 0.0:
		problems.append("%s: weights must add up to more than 0" % field)


static func _check_entry(k: int, entry: Variant, problems: PackedStringArray) -> void:
	if typeof(entry) != TYPE_DICTIONARY:
		problems.append("entry %d must be an object" % k)
		return
	for field: Variant in entry:
		if not ENTRY_FIELDS.has(field):
			problems.append("entry %d: unknown field '%s'" % [k, field])
	if entry.has("group"):
		if entry.has("item") or not GROUPS.has(entry["group"]):
			problems.append("entry %d: 'group' must be one of %s" % [k, ", ".join(GROUPS)])
	elif str(entry.get("item", "")).is_empty():
		problems.append("entry %d needs an 'item'" % k)
	if float(entry.get("weight", 0.0)) <= 0.0:
		problems.append("entry %d: weight must be above 0" % k)
	if int(entry.get("min", 1)) < 1 or int(entry.get("max", 1)) < int(entry.get("min", 1)):
		problems.append("entry %d: needs 1 <= min <= max" % k)
