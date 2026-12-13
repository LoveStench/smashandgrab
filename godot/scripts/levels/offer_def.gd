class_name OfferDef
extends RefCounted
## The hulks on offer, from data/offer.json (DESIGN §5 and §8, Drafts 43-45):
## the small hulks change every `small_window_seconds` of real time or by a
## paid reroll; the big event hulk lasts `event_window_seconds` and is never
## rerolled. Every offer holds one hulk of a low difficulty and one of a high.

const SCHEMA := {
	"small_window_seconds": { "type": TYPE_INT, "min": 60.0, "max": 604800.0 },
	"event_window_seconds": { "type": TYPE_INT, "min": 60.0, "max": 2419200.0 },
	"reroll_bits": { "type": TYPE_INT, "min": 0.0, "max": 100000.0 },
	"event_width": { "type": TYPE_INT, "min": 3.0, "max": 20.0 },
	"event_height": { "type": TYPE_INT, "min": 3.0, "max": 20.0 },
	"event_air_seconds": { "type": TYPE_FLOAT, "min": 10.0, "max": 3600.0 },
	"low_difficulties": { "type": TYPE_ARRAY, "min_items": 1 },
	"high_difficulties": { "type": TYPE_ARRAY, "min_items": 1 },
	"event_names": { "type": TYPE_ARRAY, "min_items": 1 },
}

var small_window_seconds: int = 1800
var event_window_seconds: int = 7200
var reroll_bits: int = 100
var event_width: int = 12
var event_height: int = 8
## Air on the event hulk (small hulks use raid.json's oxygen_seconds).
var event_air_seconds: float = 360.0
## Every offer holds at least one hulk from each list (difficulty ids).
var low_difficulties := PackedStringArray(["easy", "medium"])
var high_difficulties := PackedStringArray(["extreme", "good_luck"])
var event_names := PackedStringArray(["The Leviathan"])


static func from_dict(data: Dictionary) -> OfferDef:
	var def := OfferDef.new()
	DataSchema.apply(def, data)
	for key: String in ["low_difficulties", "high_difficulties", "event_names"]:
		if data.get(key) is Array:
			def.set(key, PackedStringArray(data[key]))
	return def


## Problems with the difficulty ids (checked against `known` ids by the lint).
static func cross_check(data: Dictionary, known: PackedStringArray) -> PackedStringArray:
	var problems := PackedStringArray()
	for key: String in ["low_difficulties", "high_difficulties"]:
		for id: Variant in data.get(key, []):
			if not known.has(str(id)):
				problems.append("%s '%s' is not a difficulty" % [key, id])
	return problems
