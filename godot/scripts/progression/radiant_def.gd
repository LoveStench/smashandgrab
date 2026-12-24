class_name RadiantDef
extends RefCounted
## An NPC's radiant quests (data/radiant, Draft 51): templates rolled into a
## new quest each time once the side line is done. A roll takes the templates
## in turn, so the same one never comes twice running, and picks the count and
## (with `vary`) one more condition from the template's lists. The same seed,
## NPC and number always give the same quest, so nothing but the number done
## is saved.

const ID_PREFIX := "radiant:"
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"npc": { "type": TYPE_STRING },
	"line_open": { "type": TYPE_STRING },
	"line_ready": { "type": TYPE_STRING },
	"templates": { "type": TYPE_ARRAY, "min_items": 2 },
}
const TEMPLATE_SCHEMA := {
	"name": { "type": TYPE_STRING },
	"text": { "type": TYPE_STRING },
	"objective": { "type": TYPE_DICTIONARY },
	"counts": { "type": TYPE_ARRAY, "min_items": 1 },
	"bits": { "type": TYPE_ARRAY, "min_items": 1 },
	"parts": { "type": TYPE_DICTIONARY },
	"vary": { "type": TYPE_DICTIONARY, "optional": true },
	"min_ritual_level": { "type": TYPE_INT, "min": 1.0, "max": 20.0, "optional": true },
}

var id: String = ""
var npc: String = ""
var line_open: String = ""
var line_ready: String = ""
var templates: Array[Dictionary] = []


static func from_dict(data: Dictionary) -> RadiantDef:
	var def := RadiantDef.new()
	var plain: Dictionary = data.duplicate()
	plain.erase("templates")
	DataSchema.apply(def, plain)
	for entry: Variant in data.get("templates", []):
		if entry is Dictionary:
			def.templates.append(entry)
	return def


## The save key of the NPC's `number`th radiant quest.
static func quest_id(npc_id: String, number: int) -> String:
	return "%s%s:%d" % [ID_PREFIX, npc_id, number]


## Radiant quest `number` (from 0) for this seed. `names` turns the varied
## value into words (a Callable taking the field and the value). Templates that
## wait for a higher ritual level are left out.
func roll(seed_value: int, number: int, names: Callable, ritual_level: int = 0) -> SideQuestDef:
	var open: Array[Dictionary] = open_templates(ritual_level)
	var first: int = absi(hash([seed_value, npc])) % open.size()
	var template: Dictionary = open[(first + number) % open.size()]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, npc, number])
	var counts: Array = template["counts"]
	var size: int = rng.randi_range(0, counts.size() - 1)
	var rules: Dictionary = (template["objective"] as Dictionary).duplicate()
	rules["count"] = counts[size]
	var words := { "count": int(counts[size]) }
	if template.has("vary"):
		var values: Array = template["vary"]["values"]
		var field: String = template["vary"]["field"]
		rules[field] = values[rng.randi_range(0, values.size() - 1)]
		words["value"] = names.call(field, rules[field])
	var quest := SideQuestDef.new()
	quest.id = quest_id(npc, number)
	quest.npc = npc
	quest.name = template["name"]
	quest.text = (template["text"] as String).format(words)
	quest.objective = ObjectiveDef.from_dict(rules)
	quest.line_open = line_open
	quest.line_ready = line_ready
	quest.reward_bits = int(template["bits"][size])
	quest.reward_items = template["parts"]
	return quest


func open_templates(ritual_level: int) -> Array[Dictionary]:
	return templates.filter(
		func(template: Dictionary) -> bool:
			return int(template.get("min_ritual_level", 0)) <= ritual_level,
	)


## Every objective a template can roll, for the lint.
static func objectives_of(template: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var vary: Dictionary = template.get("vary", { })
	for value: Variant in vary.get("values", [""]):
		for count: Variant in template.get("counts", []):
			var rules: Dictionary = (template.get("objective", { }) as Dictionary).duplicate()
			rules["count"] = count
			if vary.has("field"):
				rules[vary["field"]] = value
			found.append(rules)
	return found


static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if from_dict(data).open_templates(0).size() < 2:
		problems.append("needs two templates open at ritual level 0")
	for template: Variant in data.get("templates", []):
		if not template is Dictionary:
			problems.append("a template is not an object")
			continue
		var where: String = "template '%s'" % template.get("name", "")
		var shape: PackedStringArray = DataSchema.validate(template, TEMPLATE_SCHEMA)
		for problem: String in shape:
			problems.append("%s: %s" % [where, problem])
		if not shape.is_empty():
			continue
		if (template["counts"] as Array).size() != (template["bits"] as Array).size():
			problems.append("%s: needs one 'bits' for each of its 'counts'" % where)
		problems.append_array(TreeDef.check_parts(template["parts"], where))
		for rules: Dictionary in objectives_of(template):
			for problem: String in ObjectiveDef.cross_check(rules):
				if not problems.has("%s: %s" % [where, problem]):
					problems.append("%s: %s" % [where, problem])
	return problems
