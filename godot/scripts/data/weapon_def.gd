class_name WeaponDef
extends RefCounted
## One ranged weapon from data/weapons/<id>.json. ammo_per_shot 0 means it
## never runs out (the pistol fallback).

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"fire_rate": { "type": TYPE_FLOAT, "min": 0.1, "max": 60.0 },
	"projectile_speed": { "type": TYPE_FLOAT, "min": 1.0, "max": 1900.0 },
	"spread_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 90.0 },
	"max_range": { "type": TYPE_FLOAT, "min": 1.0 },
	"ammo_per_shot": { "type": TYPE_INT, "min": 0.0 },
	"fire_cue": { "type": TYPE_STRING },
}

var id: String = ""
var display_name: String = ""
var damage: float = 0.0
var fire_rate: float = 1.0
var projectile_speed: float = 1.0
var spread_degrees: float = 0.0
var max_range: float = 1.0
var ammo_per_shot: int = 0
var fire_cue: String = ""


static func from_dict(data: Dictionary) -> WeaponDef:
	var def := WeaponDef.new()
	DataSchema.apply(def, data)
	return def
