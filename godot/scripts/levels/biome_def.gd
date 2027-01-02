class_name BiomeDef
extends RefCounted
## One biome from data/biomes (DESIGN §8): its name, whether levels use it
## yet, its tint on the one Stage 4 tile set (plan D5; real tile sets come in
## Stage 7) and its sleeper mix. The biome list is data: a planned biome
## needs chunks before it can be switched on.

const STATUSES: Array[String] = ["implemented", "planned"]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"status": { "type": TYPE_STRING, "values": STATUSES },
	"floor_tint": { "type": TYPE_STRING },
	"wall_tint": { "type": TYPE_STRING },
	"sleepers": { "type": TYPE_DICTIONARY },
	"nest_weight": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"family": { "type": TYPE_STRING, "values": ItemDef.FAMILIES, "optional": true },
	"prop_weights": { "type": TYPE_DICTIONARY, "optional": true },
}

var id: String = ""
var name: String = ""
var status: String = "planned"
var floor_tint := Color.WHITE
var wall_tint := Color.WHITE
## Enemy ids for sleeper spots and their weights (Draft 28: weights, so the
## mix can match the playtested test level: mostly swarmers).
var sleepers := PackedStringArray()
var sleeper_weights := PackedInt32Array()
## How strongly nests prefer this biome's rooms (higher first).
var nest_weight: float = 1.0
## The family most parts in its containers come from ("" = no leaning, Draft 109).
var family: String = ""
## Its own mix of prop containers (id -> weight); empty uses the generator's.
var prop_weights: Dictionary = { }


static func from_dict(data: Dictionary) -> BiomeDef:
	var def := BiomeDef.new()
	def.id = str(data.get("id", ""))
	def.name = str(data.get("name", ""))
	def.status = str(data.get("status", "planned"))
	def.floor_tint = Color.from_string(str(data.get("floor_tint", "ffffff")), Color.WHITE)
	def.wall_tint = Color.from_string(str(data.get("wall_tint", "ffffff")), Color.WHITE)
	var mix: Variant = data.get("sleepers", { })
	if typeof(mix) == TYPE_DICTIONARY:
		for enemy: Variant in mix:
			def.sleepers.append(str(enemy))
			def.sleeper_weights.append(maxi(int(mix[enemy]), 0))
	def.nest_weight = float(data.get("nest_weight", 1.0))
	def.family = str(data.get("family", ""))
	def.prop_weights = data.get("prop_weights", { })
	return def


func is_implemented() -> bool:
	return status == "implemented"


func sleeper_total() -> int:
	var total: int = 0
	for w: int in sleeper_weights:
		total += w
	return total


## The sleeper for `roll` in 0 .. sleeper_total() - 1 (weighted pick).
func roll_sleeper(roll: int) -> String:
	for k: int in sleepers.size():
		roll -= sleeper_weights[k]
		if roll < 0:
			return sleepers[k]
	return filler()


## The most common sleeper (the first of the heaviest): stands in for a
## capped roll.
func filler() -> String:
	var best: int = 0
	for k: int in sleepers.size():
		if sleeper_weights[k] > sleeper_weights[best]:
			best = k
	return sleepers[best] if not sleepers.is_empty() else ""


## Tints must parse as colours and sleeper weights be whole numbers above 0;
## returns the problems.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in ["floor_tint", "wall_tint"]:
		if not Color.html_is_valid(str(data.get(field, ""))):
			problems.append("%s '%s' must be a hex colour" % [field, data.get(field, "")])
	var mix: Variant = data.get("sleepers", { })
	if data.has("sleepers") and typeof(mix) == TYPE_DICTIONARY:
		if (mix as Dictionary).is_empty():
			problems.append("sleepers needs at least one enemy")
		for id: Variant in mix:
			var w: Variant = mix[id]
			var number: bool = typeof(w) == TYPE_FLOAT or typeof(w) == TYPE_INT
			if not number or float(w) < 1.0 or float(w) != floorf(float(w)):
				problems.append("sleeper '%s' weight must be a whole number, 1 or more" % id)
	problems.append_array(GenDef.check_props(data.get("prop_weights", { })))
	return problems
