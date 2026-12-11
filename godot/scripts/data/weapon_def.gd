class_name WeaponDef
extends RefCounted
## One ranged weapon from data/weapons/<id>.json. ammo_per_shot 0 means it
## never runs out (the revolver fallback).

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"display_name": { "type": TYPE_STRING },
	"damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"fire_rate": { "type": TYPE_FLOAT, "min": 0.1, "max": 60.0 },
	"projectile_speed": { "type": TYPE_FLOAT, "min": 1.0, "max": 1900.0 },
	"spread_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 90.0 },
	"max_range": { "type": TYPE_FLOAT, "min": 1.0 },
	"knockback": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0 },
	"pierce": { "type": TYPE_INT, "min": 0.0, "max": 10.0 },
	"shot_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 16.0 },
	"punch": { "type": TYPE_FLOAT, "min": 0.0, "max": 8.0 },
	"ammo_per_shot": { "type": TYPE_INT, "min": 0.0 },
	"fire_cue": { "type": TYPE_STRING },
	"noise": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"pellets": { "type": TYPE_INT, "min": 1.0, "max": 16.0, "optional": true },
}

var id: String = ""
var display_name: String = ""
var damage: float = 0.0
var fire_rate: float = 1.0
var projectile_speed: float = 1.0
var spread_degrees: float = 0.0
var max_range: float = 1.0
var knockback: float = 0.0 ## Impulse along the shot on each enemy hit.
var pierce: int = 0 ## Extra enemies one shot passes through after the first.
var shot_radius: float = 2.0 ## Added to the enemy radius for hits (bigger = easier to hit).
var punch: float = 1.0 ## Scales the shot's feel: shake, camera kick, recoil, muzzle flash.
var ammo_per_shot: int = 0
var fire_cue: String = ""
## Gunfire noise (Draft 28): firing wakes sleepers within this many pixels,
## through walls (louder guns reach further). 0 = silent.
var noise: float = 0.0
## Projectiles per shot, each with its own random angle inside the spread
## (the shotgun); 1 for everything else.
var pellets: int = 1


static func from_dict(data: Dictionary) -> WeaponDef:
	var def := WeaponDef.new()
	DataSchema.apply(def, data)
	return def
