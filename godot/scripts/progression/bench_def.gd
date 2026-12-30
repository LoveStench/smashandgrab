class_name BenchDef
extends RefCounted
## What the bench charges for work on gear (data/bench.json, Draft 88), each by
## the piece's rarity, common to epic, and when the fabricator opens.

const SCHEMA := {
	"reroll_bits": { "type": TYPE_ARRAY, "min_items": GearRules.TIERS },
	"inherit_bits": { "type": TYPE_ARRAY, "min_items": GearRules.TIERS },
	"copy_bits": { "type": TYPE_ARRAY, "min_items": GearRules.TIERS },
	"fabricator_from_level": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
}
const PRICES: Array[String] = ["reroll_bits", "inherit_bits", "copy_bits"]

var reroll_bits: Array = [30, 50, 90, 150]
var inherit_bits: Array = [80, 140, 250, 400]
## On top of the piece's full recipe.
var copy_bits: Array = [40, 80, 160, 300]
## The ritual level the fabricator opens at.
var fabricator_from_level: int = 3


static func from_dict(data: Dictionary) -> BenchDef:
	var def := BenchDef.new()
	DataSchema.apply(def, data)
	return def


## Problems the schema cannot see.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in PRICES:
		var prices: Variant = data.get(field, [])
		if not prices is Array:
			continue
		for price: Variant in prices:
			if not (price is float or price is int) or float(price) < 0.0:
				problems.append("%s: '%s' is not a price" % [field, price])
	return problems


func reroll_price(tier: int) -> int:
	return _at(reroll_bits, tier)


func inherit_price(tier: int) -> int:
	return _at(inherit_bits, tier)


func copy_price(tier: int) -> int:
	return _at(copy_bits, tier)


static func _at(prices: Array, tier: int) -> int:
	return int(prices[clampi(tier, 0, prices.size() - 1)])
