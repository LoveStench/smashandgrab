class_name FirstRunDef
extends RefCounted
## The first run's numbers and lessons, from data/first_run.json (Draft 94).

const SCHEMA := {
	"kit": { "type": TYPE_ARRAY, "min_items": 1 },
	"upgrade": { "type": TYPE_STRING },
	"last_of_the_first": { "type": TYPE_STRING },
	"lessons": { "type": TYPE_ARRAY, "min_items": 1 },
}

## What Gideon gives you: the first is the gun in your hand.
var kit := PackedStringArray()
## The upgrade you are walked through buying.
var upgrade: String = ""
## The lesson that ends the walk through the ship; the rest come one at a time.
var last_of_the_first: String = ""
## In order: the first one that fits is shown.
var lessons: Array[LessonDef] = []


static func from_dict(data: Dictionary) -> FirstRunDef:
	var def := FirstRunDef.new()
	def.kit = PackedStringArray(data.get("kit", []))
	def.upgrade = str(data.get("upgrade", ""))
	def.last_of_the_first = str(data.get("last_of_the_first", ""))
	for each: Variant in data.get("lessons", []):
		if each is Dictionary:
			def.lessons.append(LessonDef.from_dict(each))
	return def


func lesson(id: String) -> LessonDef:
	for each: LessonDef in lessons:
		if each.id == id:
			return each
	return null


## Problems in the lessons themselves. `npcs`, `items` are the ids that exist.
static func cross_check(data: Dictionary, npcs: Array, items: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	for id: Variant in data.get("kit", []):
		if not items.has(str(id)):
			problems.append("kit names '%s', which is no item" % id)
	var seen := PackedStringArray()
	for each: Variant in data.get("lessons", []):
		if not each is Dictionary:
			problems.append("a lesson is not an object")
			continue
		var where: String = "lesson '%s'" % each.get("id", "")
		for problem: String in DataSchema.validate(each, LessonDef.SCHEMA):
			problems.append("%s: %s" % [where, problem])
		if seen.has(str(each.get("id", ""))):
			problems.append("%s is there twice" % where)
		if each.has("after") and not seen.has(str(each["after"])):
			problems.append("%s comes after '%s', which is not above it" % [where, each["after"]])
		if not npcs.has(str(each.get("who", ""))):
			problems.append("%s: no npc '%s'" % [where, each.get("who", "")])
		if str(each.get("words", "")).length() > LessonDef.MOST_LETTERS:
			problems.append("%s: over %d letters" % [where, LessonDef.MOST_LETTERS])
		seen.append(str(each.get("id", "")))
	if not seen.has(str(data.get("last_of_the_first", ""))):
		problems.append("last_of_the_first is no lesson")
	return problems
