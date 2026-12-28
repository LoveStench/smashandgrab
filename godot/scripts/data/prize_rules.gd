class_name PrizeRules
extends RefCounted
## data/prizes.json: the prizes there are, and which one a hulk holds.

const SCHEMA := {
	"reach": { "type": TYPE_FLOAT, "min": 16.0, "max": 120.0 },
	"prizes": { "type": TYPE_DICTIONARY },
}

## How close you must be to take one.
var reach: float = 44.0
## In file order.
var prizes: Dictionary[String, PrizeDef] = { }


static func from_dict(data: Dictionary) -> PrizeRules:
	var rules := PrizeRules.new()
	rules.reach = float(data.get("reach", rules.reach))
	var raw: Dictionary = data.get("prizes", { })
	for prize_id: String in raw:
		rules.prizes[prize_id] = PrizeDef.from_dict(prize_id, raw[prize_id])
	return rules


## The prize of the hulk with this seed and these biomes, or "" if none fits.
## Its own random stream, so nothing else about the hulk changes.
func id_for(hulk: HulkDef) -> String:
	var fits := PackedStringArray()
	for prize: PrizeDef in prizes.values():
		if hulk.has_biome(prize.biome):
			fits.append(prize.id)
	if fits.is_empty():
		return ""
	return fits[absi(hash([hulk.level_seed, "prize"])) % fits.size()]
