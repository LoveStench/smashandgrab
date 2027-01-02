class_name PrizeDef
extends RefCounted
## The one prize a hulk holds (DESIGN §5, Draft 68), from "prizes" in
## data/prizes.json. You see it before you launch, and taking it changes the
## rest of the raid. What each one does is in RaidPrize.

const CORE := "reactor_core"
const VAULT := "specimen_vault"
const HEART := "the_heart"
const SEED := "first_seed"
## Every id RaidPrize knows; the lint refuses any other.
const KNOWN: Array[String] = [CORE, VAULT, HEART, SEED]
const SCHEMA := {
	"name": { "type": TYPE_STRING },
	"biome": { "type": TYPE_STRING },
	"tip": { "type": TYPE_STRING },
	"act": { "type": TYPE_STRING },
	"warning": { "type": TYPE_STRING },
	"color": { "type": TYPE_STRING, "optional": true },
	"table": { "type": TYPE_STRING },
	"rolls": { "type": TYPE_INT, "min": 1.0, "max": 12.0 },
	"quality": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"uses": { "type": TYPE_INT, "min": 1.0, "max": 4.0 },
	"creatures": { "type": TYPE_ARRAY, "optional": true },
	"health": { "type": TYPE_FLOAT, "min": 1.0, "max": 20.0, "optional": true },
	"holds_threat": { "type": TYPE_BOOL, "optional": true },
	"air_rate": { "type": TYPE_FLOAT, "min": 1.0, "max": 5.0, "optional": true },
	"dark": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.95, "optional": true },
	"shut_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 180.0, "optional": true },
	"cuts": { "type": TYPE_INT, "min": 1.0, "max": 3.0, "optional": true },
	"cut_damage": { "type": TYPE_FLOAT, "min": 1.0, "max": 1000.0, "optional": true },
}

var id: String = ""
var name: String = ""
## Only hulks with this biome hold it, in a room of it.
var biome: String = ""
## What the LAUNCH BAY says about it.
var tip: String = ""
## The words after F, and what the HUD says when you do it.
var act: String = ""
var warning: String = ""
## Its light on the hulk, seen from the cannon.
var color: String = "ffd60a"
## What it pays: this many rolls of a loot table, at this much more quality.
var table: String = ""
var rolls: int = 1
var quality: float = 0.0
var threat: float = 0.0
## How many times it can be taken (the vault's cells).
var uses: int = 1
## What comes out: an elite for each cell, or the Heart's kind.
var creatures: Array = []
## The Heart's health, as so many of its kind.
var health: float = 1.0
## Afterwards threat never falls.
var holds_threat: bool = false
## Afterwards air runs out this many times faster, and it is this dark (0-1).
var air_rate: float = 1.0
var dark: float = 0.0
## The ways out open again after this long, whatever happens.
var shut_seconds: float = 0.0
## The First seed: slashes each doorway's vines take, and the shot damage that
## counts as one.
var cuts: int = 3
var cut_damage: float = 40.0


static func from_dict(prize_id: String, data: Dictionary) -> PrizeDef:
	var def := PrizeDef.new()
	DataSchema.apply(def, data)
	def.id = prize_id
	return def


## Problems with the whole file. `tables`, `biomes` and `enemies` are the ids
## there are.
static func check_all(
	data: Dictionary,
	tables: Array,
	biomes: Array,
	enemies: Array,
) -> PackedStringArray:
	var problems := PackedStringArray()
	for prize_id: String in data.get("prizes", { }):
		if not KNOWN.has(prize_id):
			problems.append("prize '%s' has nothing that makes it work" % prize_id)
		var raw: Variant = data["prizes"][prize_id]
		if typeof(raw) != TYPE_DICTIONARY:
			problems.append("prize '%s' must be an object" % prize_id)
			continue
		for problem: String in DataSchema.validate(raw, SCHEMA):
			problems.append("prize '%s' %s" % [prize_id, problem])
		if not tables.has(raw.get("table")):
			problems.append("prize '%s' table has no loot file" % prize_id)
		if not biomes.has(raw.get("biome")):
			problems.append("prize '%s' biome has no biome file" % prize_id)
		for creature: Variant in raw.get("creatures", []):
			if not enemies.has(creature):
				problems.append("prize '%s' creature '%s' has no file" % [prize_id, creature])
		if (
			prize_id == VAULT
			and (raw.get("creatures", []) as Array).size() < int(raw.get("uses", 1))
		):
			problems.append("prize '%s' needs a creature for each cell" % prize_id)
	return problems
