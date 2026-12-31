class_name ObjectiveDef
extends RefCounted
## What a side or radiant quest asks for (Draft 51): kill, launch (at a hulk, dead
## or alive after, Draft 107), extract, bring
## back or craft (at the bench, anything) `count` times, under any mix of conditions. A condition left out is
## not checked. Progress counts across runs, unless `without_dying` (a death
## puts it back to 0) or `one_run` (each launch does).

const KINDS: Array[String] = ["kill", "launch", "extract", "bring", "craft"]
const SCHEMA := {
	"kind": { "type": TYPE_STRING, "values": KINDS },
	"count": { "type": TYPE_INT, "min": 1.0, "max": 100000.0 },
	"without_dying": { "type": TYPE_BOOL, "optional": true },
	"one_run": { "type": TYPE_BOOL, "optional": true },
	"biome": { "type": TYPE_STRING, "optional": true },
	"min_difficulty": { "type": TYPE_STRING, "optional": true },
	"min_threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0, "optional": true },
	"enemy": { "type": TYPE_STRING, "optional": true },
	"weapon": { "type": TYPE_STRING, "optional": true },
	"horde": { "type": TYPE_BOOL, "optional": true },
	"min_pod_slots": { "type": TYPE_INT, "min": 1.0, "max": 200.0, "optional": true },
	"min_oxygen": { "type": TYPE_FLOAT, "min": 0.0, "max": 3600.0, "optional": true },
	"min_loot": { "type": TYPE_INT, "min": 0.0, "max": 1000000.0, "optional": true },
	"min_gun_rarity": { "type": TYPE_STRING, "values": Rarity.NAMES, "optional": true },
	"called_by": {
		"type": TYPE_STRING,
		"values": [HulkSummon.MINOR, HulkSummon.MAJOR],
		"optional": true,
	},
	"min_ritual_level": { "type": TYPE_INT, "min": 1.0, "max": 20.0, "optional": true },
	"item": { "type": TYPE_STRING, "optional": true },
	"item_kind": { "type": TYPE_STRING, "values": ItemDef.TAKE_HOME_KINDS, "optional": true },
	"min_rarity": { "type": TYPE_STRING, "values": Rarity.NAMES, "optional": true },
	"max_rarity": { "type": TYPE_STRING, "values": Rarity.NAMES, "optional": true },
}
## Conditions that only make sense for some kinds.
const ONLY_FOR := {
	"biome": ["kill", "launch", "extract"],
	"min_difficulty": ["kill", "launch", "extract"],
	"min_threat": ["kill", "extract"],
	"enemy": ["kill"],
	"weapon": ["kill"],
	"horde": ["kill"],
	"min_pod_slots": ["launch", "extract"],
	"min_oxygen": ["extract"],
	"min_loot": ["extract"],
	"min_gun_rarity": ["launch", "extract"],
	"called_by": ["launch", "extract"],
	"min_ritual_level": ["launch", "extract"],
	"item": ["bring"],
	"item_kind": ["bring"],
	"min_rarity": ["bring"],
	"max_rarity": ["bring"],
}

var kind: String = "kill"
var count: int = 1
var without_dying: bool = false
var one_run: bool = false
var biome: String = ""
## A difficulty id: this one or harder.
var min_difficulty: String = ""
var min_threat: float = 0.0
var enemy: String = ""
## A weapon id, or a weapon family (the bay shotgun counts as a shotgun).
var weapon: String = ""
var horde: bool = false
var min_pod_slots: int = 0
var min_oxygen: float = 0.0
var min_loot: int = 0
## The best gun taken in must be at least this rare.
var min_gun_rarity: String = ""
## The kind of ritual that called the hulk, and the ritual level at launch.
var called_by: String = ""
var min_ritual_level: int = 0
var item: String = ""
var item_kind: String = ""
var min_rarity: String = ""
var max_rarity: String = ""


static func from_dict(data: Dictionary) -> ObjectiveDef:
	var def := ObjectiveDef.new()
	DataSchema.apply(def, data)
	return def


## Problems in one objective: the schema, and conditions its kind never reads.
static func cross_check(data: Variant) -> PackedStringArray:
	if not data is Dictionary:
		return PackedStringArray(["objective must be an object"])
	var problems := PackedStringArray()
	for problem: String in DataSchema.validate(data, SCHEMA):
		problems.append("objective: %s" % problem)
	var its_kind: String = str(data.get("kind", ""))
	for field: String in ONLY_FOR:
		if data.has(field) and not (ONLY_FOR[field] as Array).has(its_kind):
			problems.append("objective: '%s' does nothing for a %s objective" % [field, its_kind])
	return problems


## A kill in this run counts.
func counts_kill(
	run: RunFacts,
	enemy_id: String,
	threat: float,
	gun: String,
	in_horde: bool,
) -> bool:
	return (
		kind == "kill" and _hulk_counts(run, threat) and (enemy.is_empty() or enemy == enemy_id)
		and (weapon.is_empty() or weapon == gun) and (in_horde or not horde)
	)


## The launch of this run counts.
func counts_launch(run: RunFacts) -> bool:
	return kind == "launch" and reachable(run)


## An extraction from this run counts.
func counts_extract(run: RunFacts, threat: float, oxygen_left: float, loot: int) -> bool:
	return (
		kind == "extract" and _hulk_counts(run, threat)
		and run.pod_slots >= min_pod_slots and oxygen_left >= min_oxygen
		and loot >= min_loot and (called_by.is_empty() or run.called_by == called_by)
		and run.ritual_level >= min_ritual_level
		and (min_gun_rarity.is_empty() or run.gun_tier >= Rarity.index(min_gun_rarity))
	)


## Something on this run's hulk can move it on: the hulk is right, whatever the
## player still has to do there.
func reachable(run: RunFacts) -> bool:
	if kind == "bring" or kind == "craft":
		return kind == "bring"
	return (
		(biome.is_empty() or run.biomes.has(biome))
		and (min_difficulty.is_empty() or run.difficulties.has(min_difficulty))
		and (called_by.is_empty() or run.called_by == called_by)
		and run.pod_slots >= min_pod_slots and run.ritual_level >= min_ritual_level
		and (min_gun_rarity.is_empty() or run.gun_tier >= Rarity.index(min_gun_rarity))
	)


## An item brought home counts.
func counts_item(def: ItemDef) -> bool:
	return (
		kind == "bring" and def != null and (item.is_empty() or item == def.id)
		and (item_kind.is_empty() or item_kind == def.kind)
		and (min_rarity.is_empty() or def.tier >= Rarity.index(min_rarity))
		and (max_rarity.is_empty() or def.tier <= Rarity.index(max_rarity))
	)


func _hulk_counts(run: RunFacts, threat: float) -> bool:
	return (
		(biome.is_empty() or run.biomes.has(biome))
		and (min_difficulty.is_empty() or run.difficulties.has(min_difficulty))
		and threat >= min_threat
	)
