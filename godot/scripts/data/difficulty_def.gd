class_name DifficultyDef
extends RefCounted
## A hulk's difficulty from data/difficulties (DESIGN §5, Drafts 40 and 41).
## Threat decides how much loot you get; difficulty decides what can be in it
## (`top_rarity`, with a tiny `lucky_chance` of better), which creatures the
## hulk holds and sends, how many can be awake at once (`crowd`), and how many
## nests and packs there are (`danger`, 0-100, which the entry reads too).

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"danger": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
	"spawn_scale": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"tough": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"crowd": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"loot_bonus": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"top_rarity": { "type": TYPE_STRING, "values": Rarity.NAMES },
	"lucky_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"plain_gear": { "type": TYPE_BOOL, "optional": true },
	"arrivals": { "type": TYPE_DICTIONARY },
	"tough_arrivals": { "type": TYPE_DICTIONARY },
	"sleeper_kinds": { "type": TYPE_ARRAY, "min_items": 1 },
	"pack_leader": { "type": TYPE_STRING, "optional": true },
	"elite_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"color": { "type": TYPE_STRING },
	"part_rarity": { "type": TYPE_STRING, "values": Rarity.NAMES },
	"hearts": { "type": TYPE_BOOL, "optional": true },
	"loot_amount": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0, "optional": true },
	"toughness": { "type": TYPE_FLOAT, "min": 0.5, "max": 5.0, "optional": true },
	"pack_leaders": { "type": TYPE_INT, "min": 0.0, "max": 4.0, "optional": true },
	"nest_pack": { "type": TYPE_INT, "min": 0.0, "max": 20.0, "optional": true },
	"elite_brutes": { "type": TYPE_BOOL, "optional": true },
	"hunted": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"hunt_rest": { "type": TYPE_FLOAT, "min": 0.1, "max": 2.0, "optional": true },
	"captain": { "type": TYPE_STRING },
	"captain_health": { "type": TYPE_FLOAT, "min": 1.0, "max": 5000.0 },
}
## Sleeper caps (brutes, howlers) grow by this much per point of `tough`.
const CAPS_PER_TOUGH := 5.0

var id: String = ""
var name: String = "Medium"
var danger: int = 30
## Multiplies the stream's and the horde's spawn rate.
var spawn_scale: float = 1.0
## Share of those spawns drawn from the tough kinds.
var tough: float = 0.0
## Multiplies how many enemies may be awake at once (never past the raid's
## horde_max_awake, the swarm budget).
var crowd: float = 1.0
var loot_bonus: float = 0.0
## The best rarity its loot rolls give, except for a lucky drop: a roll above
## it stays as it is this often (0-1).
var top_rarity: String = "prismatic"
var lucky_chance: float = 0.0
## Gear found here has two stat lines and no build line (Draft 76).
var plain_gear: bool = false
## Creatures that arrive from off screen (id -> weight), and the tough ones.
var arrivals: Dictionary = { "swarmer": 6, "drifter": 2, "bloater": 1, "spitter": 2 }
var tough_arrivals: Dictionary = { "brute": 2, "bloater": 1, "spitter": 2, "lasso": 1 }
## Creatures found asleep here; empty means any the biome holds.
var sleeper_kinds: Array = []
## Creature at the head of each roaming pack ("" for none).
var pack_leader: String = ""
## Share of creatures that are elite, where the kind has an elite.
var elite_share: float = 0.0
var color: String = "ffffff"
## The best monster part it drops, and whether it holds black hearts (Draft 59).
var part_rarity: String = "common"
var hearts: bool = false
## What the Deepenings change: more in every drop, every creature's health,
## how many leaders a pack has, how many creatures a broken nest turns elite,
## brutes among the elites.
var loot_amount: float = 1.0
var toughness: float = 1.0
var pack_leaders: int = 1
var nest_pack: int = 0
var elite_brutes: bool = false
## What leads each wave at rank S: the toughest creature the hulk already has.
var captain: String = "swarmer"
var captain_health: float = 150.0
## The chance that the Scorpion is on the hulk (StalkerCall).
var hunted: float = 0.0
## Fended off, it stays away this much of its usual time (the Sixth Deepening).
var hunt_rest: float = 1.0


static func from_dict(data: Dictionary) -> DifficultyDef:
	var def := DifficultyDef.new()
	DataSchema.apply(def, data)
	return def


## The same difficulty, to change (the data's own is shared).
func copy() -> DifficultyDef:
	var made := DifficultyDef.new()
	for field: String in SCHEMA:
		made.set(field, get(field))
	return made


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


func top_tier() -> int:
	return Rarity.index(top_rarity)


func may_sleep(enemy_id: String) -> bool:
	return sleeper_kinds.is_empty() or sleeper_kinds.has(enemy_id)


## An id from `mix` (id -> weight), or "" if it is empty.
static func roll_mix(mix: Dictionary, rng: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for id: String in mix:
		total += float(mix[id])
	var roll: float = rng.randf() * total
	for id: String in mix:
		roll -= float(mix[id])
		if roll < 0.0:
			return id
	return "" if mix.is_empty() else str(mix.keys()[-1])


## Every creature the data names (the lint checks that each has a file).
static func enemy_ids(data: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for field: String in ["arrivals", "tough_arrivals"]:
		if typeof(data.get(field)) == TYPE_DICTIONARY:
			for id: Variant in data[field]:
				ids.append(str(id))
	if typeof(data.get("sleeper_kinds")) == TYPE_ARRAY:
		for id: Variant in data["sleeper_kinds"]:
			ids.append(str(id))
	if not str(data.get("pack_leader", "")).is_empty():
		ids.append(str(data["pack_leader"]))
	return ids


## Both arrival mixes need creatures, each with a weight above 0.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in ["arrivals", "tough_arrivals"]:
		if typeof(data.get(field)) != TYPE_DICTIONARY:
			continue
		var mix: Dictionary = data[field]
		if mix.is_empty():
			problems.append("%s needs at least one enemy" % field)
		for id: Variant in mix:
			var weight: Variant = mix[id]
			var number: bool = typeof(weight) == TYPE_FLOAT or typeof(weight) == TYPE_INT
			if not number or float(weight) <= 0.0:
				problems.append("%s '%s' weight must be a number above 0" % [field, id])
	return problems


## One of `all` by `odds` (id -> weight; none given, each is as likely), or a
## plain one if there are none.
static func pick(
	all: Array[DifficultyDef],
	rng: RandomNumberGenerator,
	odds: Dictionary = { },
) -> DifficultyDef:
	if all.is_empty():
		return DifficultyDef.new()
	if odds.is_empty():
		return all[rng.randi_range(0, all.size() - 1)]
	return find(all, roll_mix(odds, rng))


## The one of `all` with this id, or the hardest if none has it.
static func find(all: Array[DifficultyDef], wanted: String) -> DifficultyDef:
	for def: DifficultyDef in all:
		if def.id == wanted:
			return def
	return all[-1]
