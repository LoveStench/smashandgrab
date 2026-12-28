class_name PatternDef
extends RefCounted
## How the shooters at the end of a wave behave (DESIGN §5, Draft 68), from
## data/patterns.json: from which rank they come, how long they get to take
## their places, and the patterns there are. The numbers are tuned live (F3).

const SCHEMA := {
	"from_rank": { "type": TYPE_INT, "min": 1.0, "max": 3.0 },
	"after_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"gather_seconds": { "type": TYPE_FLOAT, "min": 0.5, "max": 20.0 },
	"stand_range": { "type": TYPE_FLOAT, "min": 60.0, "max": 400.0 },
	"toughness": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"patterns": { "type": TYPE_DICTIONARY },
}
## Bullets a pattern may put in the air at once: well under the pool, so aimed
## shots still fit beside it.
const MOST_BULLETS := 100

## Index into ThreatMeter.RANKS (2 is rank A).
var from_rank: int = 2
## The group arrives this long after its wave.
var after_seconds: float = 2.0
## It fires with whoever is in place once this has passed.
var gather_seconds: float = 5.0
## How far from the player they stop.
var stand_range: float = 250.0
## Shooters have this many times the health of their kind, so most groups get
## to fire. The ones that burst into a ring are not tougher.
var toughness: float = 2.5
var patterns: Array[ShotPattern] = []


static func from_dict(data: Dictionary) -> PatternDef:
	var def := PatternDef.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("patterns")
	DataSchema.apply(def, plain)
	var raw: Dictionary = data.get("patterns", { })
	for pattern_id: String in raw:
		def.patterns.append(ShotPattern.from_dict(pattern_id, raw[pattern_id]))
	return def


func pattern(pattern_id: String) -> ShotPattern:
	for each: ShotPattern in patterns:
		if each.id == pattern_id:
			return each
	return null


## Problems the schema cannot see. `enemy_ids` are the creatures there are.
static func cross_check(data: Dictionary, enemy_ids: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	if typeof(data.get("patterns")) != TYPE_DICTIONARY:
		return problems
	var on_easy: bool = false
	for pattern_id: String in data["patterns"]:
		var raw: Variant = data["patterns"][pattern_id]
		if typeof(raw) != TYPE_DICTIONARY:
			problems.append("pattern '%s' must be an object" % pattern_id)
			continue
		var fields: PackedStringArray = DataSchema.validate(raw, ShotPattern.SCHEMA)
		for problem: String in fields:
			problems.append("pattern '%s' %s" % [pattern_id, problem])
		if not fields.is_empty():
			continue
		problems.append_array(ShotPattern.cross_check(pattern_id, raw))
		var made: ShotPattern = ShotPattern.from_dict(pattern_id, raw)
		if not enemy_ids.has(made.creature):
			problems.append("pattern '%s' creature has no enemy file" % pattern_id)
		if made.most_bullets() > MOST_BULLETS:
			problems.append("pattern '%s' fires more than %d bullets" % [pattern_id, MOST_BULLETS])
		on_easy = on_easy or (made.weight > 0.0 and made.least_danger <= 10)
	if not on_easy:
		problems.append("no pattern for the easiest hulks (one with least_danger 10 or less)")
	return problems
