class_name PlantsDef
extends RefCounted
## The Biodome's tall plants (DESIGN §8, Draft 110), from data/plants.json.

const SCHEMA := {
	"health": { "type": TYPE_FLOAT, "min": 1.0, "max": 500.0 },
	"wake_reach": { "type": TYPE_FLOAT, "min": 0.0, "max": 64.0 },
	"rustle_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 60.0 },
	"rustle_reach": { "type": TYPE_FLOAT, "min": 0.0, "max": 1200.0 },
	"shake_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"part_margin": { "type": TYPE_FLOAT, "min": 0.0, "max": 32.0 },
	"part_push": { "type": TYPE_FLOAT, "min": 0.0, "max": 24.0 },
}

## Damage a tile of them takes before it is cut.
var health: float = 28.0
## A creature that wakes bursts the plants this close to its middle.
var wake_reach: float = 22.0
## Every so often one sleeper this close to you stirs and its plants shake.
var rustle_seconds: float = 1.6
var rustle_reach: float = 420.0
var shake_seconds: float = 0.5
## Round you and whatever is awake they part this far past the body, and lean
## this many pixels away (looks only).
var part_margin: float = 7.0
var part_push: float = 6.0


static func from_dict(data: Dictionary) -> PlantsDef:
	var def := PlantsDef.new()
	DataSchema.apply(def, data)
	return def
