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
	"sleepers": { "type": TYPE_ARRAY, "min_items": 1 },
	"nest_weight": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
}

var id: String = ""
var name: String = ""
var status: String = "planned"
var floor_tint := Color.WHITE
var wall_tint := Color.WHITE
## Enemy ids for sleeper spots, picked evenly (repeat an id to weight it).
var sleepers := PackedStringArray()
## How strongly nests prefer this biome's rooms (higher first).
var nest_weight: float = 1.0


static func from_dict(data: Dictionary) -> BiomeDef:
	var def := BiomeDef.new()
	def.id = str(data.get("id", ""))
	def.name = str(data.get("name", ""))
	def.status = str(data.get("status", "planned"))
	def.floor_tint = Color.from_string(str(data.get("floor_tint", "ffffff")), Color.WHITE)
	def.wall_tint = Color.from_string(str(data.get("wall_tint", "ffffff")), Color.WHITE)
	for enemy: Variant in data.get("sleepers", []):
		def.sleepers.append(str(enemy))
	def.nest_weight = float(data.get("nest_weight", 1.0))
	return def


func is_implemented() -> bool:
	return status == "implemented"


## Tints must parse as colours; returns the problems.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in ["floor_tint", "wall_tint"]:
		if not Color.html_is_valid(str(data.get(field, ""))):
			problems.append("%s '%s' must be a hex colour" % [field, data.get(field, "")])
	return problems
