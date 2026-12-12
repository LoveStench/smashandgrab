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
	"volley": { "type": TYPE_INT, "min": 1.0, "max": 16.0, "optional": true },
	"volley_pause": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"ammo_unit": { "type": TYPE_STRING, "optional": true },
	"blast_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 320.0, "optional": true },
	"blast_player_damage": { "type": TYPE_FLOAT, "min": 0.0, "optional": true },
	"blast_container_damage": { "type": TYPE_FLOAT, "min": 0.0, "optional": true },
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
## Shots in one volley (the RPG's four rockets): one press fires them all,
## `fire_rate` a second, then the gun waits `volley_pause` seconds more.
## 1 for everything else.
var volley: int = 1
var volley_pause: float = 0.0
## What one shot is called on the HUD ("shell", "rocket"; owner feedback
## 2026-12-11). Empty: the pool is shown in rounds. Set, the HUD shows how
## many shots the pool pays for, so it drops by one a shot.
var ammo_unit: String = ""
## Above 0: the shot explodes when it hits an enemy, a wall or a container,
## or at the end of its range (the RPG). damage is then what the blast does
## to every enemy in the radius (no separate direct hit), shoving them out.
var blast_radius: float = 0.0
var blast_player_damage: float = 0.0
var blast_container_damage: float = 0.0


## True for a shot that explodes (the RPG).
func explodes() -> bool:
	return blast_radius > 0.0


## The pool as the HUD shows it: shots for a gun with an ammo unit, else rounds.
func shown_ammo(rounds: int) -> int:
	if ammo_unit.is_empty() or ammo_per_shot <= 0:
		return rounds
	return floori(float(rounds) / ammo_per_shot)


## "SHELLS", "ROCKETS" or "" (rounds), for the HUD.
func ammo_word(count: int) -> String:
	if ammo_unit.is_empty():
		return ""
	return (ammo_unit if count == 1 else ammo_unit + "s").to_upper()


static func from_dict(data: Dictionary) -> WeaponDef:
	var def := WeaponDef.new()
	DataSchema.apply(def, data)
	return def
