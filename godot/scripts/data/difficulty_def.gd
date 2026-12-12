class_name DifficultyDef
extends RefCounted
## A hulk's difficulty from data/difficulties (DESIGN §5, Draft 40): how many
## enemies, nests and packs its level holds (`danger`, 0-100, which the entry
## reads too), how fast enemies arrive, how many of them are tough kinds, and
## what it adds to loot quality at every threat rank.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"danger": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
	"weight": { "type": TYPE_INT, "min": 1.0, "max": 1000.0 },
	"spawn_scale": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"tough": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"loot_bonus": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"color": { "type": TYPE_STRING },
}
## Sleeper caps (brutes, howlers) grow by this much per point of `tough`.
const CAPS_PER_TOUGH := 5.0

var id: String = ""
var name: String = "Medium"
var danger: int = 30
## How often it comes up among the hulks on offer.
var weight: int = 1
## Multiplies the stream's and the horde's spawn rate.
var spawn_scale: float = 1.0
## Share of those spawns drawn from the tough kinds.
var tough: float = 0.0
var loot_bonus: float = 0.0
var color: String = "ffffff"


static func from_dict(data: Dictionary) -> DifficultyDef:
	var def := DifficultyDef.new()
	DataSchema.apply(def, data)
	return def


## A plain difficulty of this danger (tests and tools).
static func of_danger(value: int) -> DifficultyDef:
	var def := DifficultyDef.new()
	def.danger = value
	return def


## A per-level sleeper cap at this difficulty (negative means uncapped).
func sleeper_cap(base: int) -> int:
	return base if base < 0 else roundi(base * (1.0 + tough * CAPS_PER_TOUGH))


func tint() -> Color:
	return Color(color)


## One of `all` by weight, or a plain one if there are none.
static func pick(all: Array[DifficultyDef], rng: RandomNumberGenerator) -> DifficultyDef:
	if all.is_empty():
		return DifficultyDef.new()
	var total: int = 0
	for def: DifficultyDef in all:
		total += def.weight
	var roll: int = rng.randi_range(0, total - 1)
	for def: DifficultyDef in all:
		roll -= def.weight
		if roll < 0:
			return def
	return all[-1]
