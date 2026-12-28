class_name PickRules
extends RefCounted
## When a pick of power-ups comes and what is in it (DESIGN §4, Draft 68),
## from data/picks.json.

const SCHEMA := {
	"every_waves": { "type": TYPE_INT, "min": 1.0, "max": 20.0 },
	"choices": { "type": TYPE_INT, "min": 2.0, "max": 4.0 },
	"grace_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"take_radius": { "type": TYPE_FLOAT, "min": 8.0, "max": 60.0 },
	"picks": { "type": TYPE_DICTIONARY },
}

var every_waves: int = 3
var choices: int = 3
## They cannot be taken for this long, so one that lands on you is no choice.
var grace_seconds: float = 0.8
var take_radius: float = 22.0
var picks: Array[PickDef] = []


static func from_dict(data: Dictionary) -> PickRules:
	var rules := PickRules.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("picks")
	DataSchema.apply(rules, plain)
	var raw: Dictionary = data.get("picks", { })
	for pick_id: String in raw:
		rules.picks.append(PickDef.from_dict(pick_id, raw[pick_id]))
	return rules


func pick(pick_id: String) -> PickDef:
	for each: PickDef in picks:
		if each.id == pick_id:
			return each
	return null


## Problems the schema cannot see.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if typeof(data.get("picks")) != TYPE_DICTIONARY:
		return problems
	var raw: Dictionary = data["picks"]
	for pick_id: String in raw:
		if not PickDef.KNOWN.has(pick_id):
			problems.append("pick '%s' has nothing that makes it work" % pick_id)
		if typeof(raw[pick_id]) != TYPE_DICTIONARY:
			problems.append("pick '%s' must be an object" % pick_id)
			continue
		for problem: String in DataSchema.validate(raw[pick_id], PickDef.SCHEMA):
			problems.append("pick '%s' %s" % [pick_id, problem])
		if str(raw[pick_id].get("text", "")).length() > PickDef.LONGEST_TEXT:
			problems.append("pick '%s' text is longer than %d" % [pick_id, PickDef.LONGEST_TEXT])
	if raw.size() < int(data.get("choices", 3)):
		problems.append("there are fewer picks than choices")
	return problems
