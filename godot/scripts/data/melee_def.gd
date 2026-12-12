class_name MeleeDef
extends RefCounted
## One melee attack from data/melee/<id>.json (the punch, later melee weapons).

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"container_damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"knockback": { "type": TYPE_FLOAT, "min": 0.0 },
	"reach": { "type": TYPE_FLOAT, "min": 1.0, "max": 128.0 },
	"arc_degrees": { "type": TYPE_FLOAT, "min": 1.0, "max": 360.0 },
	"cooldown": { "type": TYPE_FLOAT, "min": 0.05 },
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
var cooldown: float = 0.5


static func from_dict(data: Dictionary) -> MeleeDef:
	var def := MeleeDef.new()
	DataSchema.apply(def, data)
	return def
