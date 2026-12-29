class_name OfferDef
extends RefCounted
## The hulks on offer, from data/offer.json (DESIGN §5 and §8, Drafts 43-45
## and 59): the small hulks change every `small_window_seconds` of real time,
## or by rituals; the big event hulk lasts `event_window_seconds` and nothing
## changes it. What difficulties they roll is the ritual level's (RitualDef).

const SCHEMA := {
	"small_window_seconds": { "type": TYPE_INT, "min": 60.0, "max": 604800.0 },
	"event_window_seconds": { "type": TYPE_INT, "min": 60.0, "max": 2419200.0 },
	"event_width": { "type": TYPE_INT, "min": 3.0, "max": 20.0 },
	"event_height": { "type": TYPE_INT, "min": 3.0, "max": 20.0 },
	"event_air_seconds": { "type": TYPE_FLOAT, "min": 10.0, "max": 3600.0 },
	"event_names": { "type": TYPE_ARRAY, "min_items": 1 },
	"gear_from_level": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
	"gear_odds": { "type": TYPE_DICTIONARY },
}

var small_window_seconds: int = 7200
var event_window_seconds: int = 7200
var event_width: int = 12
var event_height: int = 8
## Air on the event hulk (small hulks use raid.json's oxygen_seconds).
var event_air_seconds: float = 360.0
var event_names := PackedStringArray(["The Leviathan"])
## From this ritual level there is one more small hulk, to gear up on, with its
## own odds (difficulty id -> weight): the others no longer roll easy ones.
var gear_from_level: int = 3
var gear_odds: Dictionary = { }


static func from_dict(data: Dictionary) -> OfferDef:
	var def := OfferDef.new()
	DataSchema.apply(def, data)
	if data.get("event_names") is Array:
		def.event_names = PackedStringArray(data["event_names"])
	return def


## Problems the schema cannot see.
static func cross_check(data: Dictionary, difficulties: PackedStringArray) -> PackedStringArray:
	var problems := PackedStringArray()
	var odds: Variant = data.get("gear_odds")
	if typeof(odds) != TYPE_DICTIONARY:
		return problems
	if (odds as Dictionary).is_empty():
		problems.append("gear_odds needs at least one difficulty")
	for id: Variant in odds:
		if not difficulties.has(str(id)):
			problems.append("gear_odds: there is no difficulty '%s'" % id)
	return problems
