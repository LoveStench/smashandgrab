class_name ShoalDef
extends RefCounted
## The numbers of Her (Stage 16), from data/shoal.json, tuned live
## (F3). Each creature's health, size and speed are its own (data/enemies/).

const SCHEMA := {
	"crouch_seconds": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"pounce_reach": { "type": TYPE_FLOAT, "min": 100.0, "max": 600.0 },
	"lead": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0 },
	"feint_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"rest_seconds": { "type": TYPE_FLOAT, "min": 0.5, "max": 15.0 },
	"open_seconds": { "type": TYPE_FLOAT, "min": 0.5, "max": 10.0 },
	"catch_radius": { "type": TYPE_FLOAT, "min": 10.0, "max": 100.0 },
	"hold_seconds": { "type": TYPE_FLOAT, "min": 0.4, "max": 5.0 },
	"free_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 3.0 },
	"grip_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"grab_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bite_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"hide_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"open_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"open_slash_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 40.0 },
	"free_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 2000.0 },
	"charge_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 4.0 },
	"meaner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.3 },
	"return_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 240.0 },
	"return_sooner": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.5 },
	"pod_return_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
}

## Her warning: how long she crouches before a pounce.
var crouch_seconds: float = 0.9
## She pounces from this close, and lands this far off at most.
var pounce_reach: float = 370.0
## How well she guesses where you are heading (1 = exactly).
var lead: float = 0.9
## Once hurt, how often she lunges for show first.
var feint_chance: float = 0.35
## Between two pounces.
var rest_seconds: float = 2.4
## How long she is open after missing.
var open_seconds: float = 2.4
## Land this close and she has you.
var catch_radius: float = 42.0
## From the grab to the bite.
var hold_seconds: float = 1.2
## Seconds of firing down her throat that break you free, whatever the gun.
var free_seconds: float = 0.5
## Added to that for each time she has had you.
var grip_seconds: float = 0.18
## Share of full health the grab costs (it never kills), and the bite.
var grab_share: float = 0.33
var bite_share: float = 0.33
## What gets through her hide, and into her open mouth; a slash in there is worth far more.
var hide_scale: float = 0.6
var open_scale: float = 2.0
var open_slash_scale: float = 10.0
## What breaking free does to her.
var free_damage: float = 250.0
## How much faster than her walk she charges in.
var charge_scale: float = 1.7
## Each quarter she has lost makes her this much faster, and her rests this much shorter.
var meaner: float = 0.1
## Pushed back, she is gone this long, less this share of it each time after.
var return_seconds: float = 35.0
var return_sooner: float = 0.25
## With a pod set off she is back within this.
var pod_return_seconds: float = 8.0


static func from_dict(data: Dictionary) -> ShoalDef:
	var def := ShoalDef.new()
	DataSchema.apply(def, data)
	return def
