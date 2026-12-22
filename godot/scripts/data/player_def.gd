class_name PlayerDef
extends RefCounted
## Player balance numbers from data/player.json.

const SCHEMA := {
	"max_health": { "type": TYPE_FLOAT, "min": 1.0 },
	"radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 16.0 },
	"move_speed": { "type": TYPE_FLOAT, "min": 1.0 },
	"dash_speed": { "type": TYPE_FLOAT, "min": 1.0 },
	"dash_duration": { "type": TYPE_FLOAT, "min": 0.01, "max": 1.0 },
	"dash_cooldown": { "type": TYPE_FLOAT, "min": 0.0 },
	"contact_guard_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"primary_weapon": { "type": TYPE_STRING },
	"secondary_weapon": { "type": TYPE_STRING },
	"melee": { "type": TYPE_STRING },
	"stim_cap": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"grenade_cap": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"starting_stims": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"starting_grenades": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"wheel_still_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0, "optional": true },
	"pair_rate": { "type": TYPE_FLOAT, "min": 1.0, "max": 2.0, "optional": true },
}

var max_health: float = 100.0
var radius: float = 9.0
var move_speed: float = 140.0
var dash_speed: float = 420.0
var dash_duration: float = 0.15
var dash_cooldown: float = 0.6
## After a swarm contact hit lands, further contact hits do nothing for this long.
var contact_guard_seconds: float = 0.35
## The weapons of a raid started without a launch ("" leaves the second slot
## empty).
var primary_weapon: String = ""
var secondary_weapon: String = ""
var melee: String = ""
## Stims and grenades carried at most, and the kit a raid starts with
## (caps are still an open design question; these are first-pass numbers).
var stim_cap: int = 5
var grenade_cap: int = 5
var starting_stims: int = 0
var starting_grenades: int = 0
## The mouse wheel switches weapon again once it has been still this long.
var wheel_still_seconds: float = 0.2
## A pair of guns fires this many times as fast as one (Draft 58).
var pair_rate: float = 1.28


static func from_dict(data: Dictionary) -> PlayerDef:
	var def := PlayerDef.new()
	DataSchema.apply(def, data)
	return def
