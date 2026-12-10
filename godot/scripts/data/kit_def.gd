class_name KitDef
extends RefCounted
## Stim and frag grenade numbers from data/kit.json (DESIGN §5, Draft 20).
## A stim heals stim_heal over stim_seconds. A grenade flies to the cursor
## (capped at grenade_range) in grenade_flight_seconds and bursts
## grenade_fuse_seconds after the throw, with the bloater's blast rules.

const SCHEMA := {
	"stim_heal": { "type": TYPE_FLOAT, "min": 1.0, "max": 1000.0 },
	"stim_seconds": { "type": TYPE_FLOAT, "min": 0.05, "max": 10.0 },
	"grenade_range": { "type": TYPE_FLOAT, "min": 32.0, "max": 1000.0 },
	"grenade_flight_seconds": { "type": TYPE_FLOAT, "min": 0.05, "max": 3.0 },
	"grenade_fuse_seconds": { "type": TYPE_FLOAT, "min": 0.05, "max": 5.0 },
	"grenade_radius": { "type": TYPE_FLOAT, "min": 8.0, "max": 320.0 },
	"grenade_enemy_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0 },
	"grenade_player_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0 },
	"grenade_container_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0 },
	"grenade_max_in_air": { "type": TYPE_INT, "min": 1.0, "max": 16.0 },
}

var stim_heal: float = 40.0
var stim_seconds: float = 1.0
var grenade_range: float = 224.0
var grenade_flight_seconds: float = 0.35
var grenade_fuse_seconds: float = 1.0
var grenade_radius: float = 72.0
var grenade_enemy_damage: float = 120.0
var grenade_player_damage: float = 30.0
var grenade_container_damage: float = 120.0
var grenade_max_in_air: int = 4


static func from_dict(data: Dictionary) -> KitDef:
	var def := KitDef.new()
	DataSchema.apply(def, data)
	return def


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(data.get("grenade_fuse_seconds", 0.0)) < float(data.get("grenade_flight_seconds", 0.0)):
		problems.append("grenade_fuse_seconds must be at least grenade_flight_seconds")
	return problems
