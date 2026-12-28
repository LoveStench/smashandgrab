class_name MeleeDef
extends RefCounted
## One melee attack from data/melee/<id>.json (the slash, later melee weapons).
## Everything a better one could change is a number here (Draft 68).

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"container_damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"knockback": { "type": TYPE_FLOAT, "min": 0.0 },
	"reach": { "type": TYPE_FLOAT, "min": 1.0, "max": 128.0 },
	"arc_degrees": { "type": TYPE_FLOAT, "min": 1.0, "max": 360.0 },
	"cooldown": { "type": TYPE_FLOAT, "min": 0.05 },
	"miss_cooldown": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"cut_cooldown": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"cut_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0, "optional": true },
	"most_cuts": { "type": TYPE_INT, "min": 0.0, "max": 64.0, "optional": true },
}

var id: String = ""
var display_name: String = ""
var damage: float = 0.0
## What one swing does to a crate or locker: more than any container's HP,
## so one punch opens it (owner playtest, Draft 36).
var container_damage: float = 0.0
var knockback: float = 0.0
var reach: float = 1.0
var arc_degrees: float = 90.0
## The wait after a swing that hit something, and after one that hit nothing
## (never the shorter of the two), so swinging at air costs you.
var cooldown: float = 0.5
var miss_cooldown: float = 0.0
## Enemy bullets in the arc are cut for this long from the start of a swing, at
## most `most_cuts` of them; a cut brings the next swing back this soon.
var cut_seconds: float = 0.0
var most_cuts: int = 0
var cut_cooldown: float = 0.2


static func from_dict(data: Dictionary) -> MeleeDef:
	var def := MeleeDef.new()
	DataSchema.apply(def, data)
	return def
