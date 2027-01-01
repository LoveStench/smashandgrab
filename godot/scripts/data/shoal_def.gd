class_name ShoalDef
extends RefCounted
## The numbers of Her and the Shoal (Stage 16), from data/shoal.json, tuned live
## (F3). Each creature's health, size and speed are its own (data/enemies/).

const SCHEMA := {
	"pack_size": { "type": TYPE_INT, "min": 0.0, "max": 40.0 },
	"refill_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"crouch_seconds": { "type": TYPE_FLOAT, "min": 0.3, "max": 3.0 },
	"pounce_reach": { "type": TYPE_FLOAT, "min": 100.0, "max": 600.0 },
	"lead": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0 },
	"feint_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"wait_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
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
	"throw_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 2000.0 },
	"feed_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 2000.0 },
	"shell_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bump_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"shove_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 900.0 },
	"drag_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 300.0 },
	"hook_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 300.0 },
	"scatter_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"feast_swarm": { "type": TYPE_INT, "min": 0.0, "max": 60.0 },
	"feast_most": { "type": TYPE_INT, "min": 0.0, "max": 120.0 },
	"feast_reach": { "type": TYPE_FLOAT, "min": 100.0, "max": 1500.0 },
	"breather_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"come_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"eat_seconds": { "type": TYPE_FLOAT, "min": 0.2, "max": 10.0 },
	"quiet_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 15.0 },
	"belly_slow": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.2 },
	"belly_slow_most": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.9 },
	"hunt_seconds": { "type": TYPE_FLOAT, "min": 5.0, "max": 120.0 },
	"patience_seconds": { "type": TYPE_FLOAT, "min": 5.0, "max": 240.0 },
}

## Helpers round her while she hunts, 0 for none; more come from off screen.
var pack_size: int = 0
## Seconds between two of them.
var refill_seconds: float = 0.3
## Her warning: how long she crouches before a pounce.
var crouch_seconds: float = 0.9
## She pounces from this close, and lands this far off at most.
var pounce_reach: float = 370.0
## How well she guesses where you are heading (1 = exactly).
var lead: float = 0.9
## Once hurt, how often she lunges for show first.
var feint_chance: float = 0.35
## How long past her rest she waits for the ring to close.
var wait_seconds: float = 3.0
## Between two pounces.
var rest_seconds: float = 3.0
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
var hide_scale: float = 0.35
var open_scale: float = 2.0
var open_slash_scale: float = 10.0
## What breaking free, a Tug in the face and a Tug down the throat do to her.
var free_damage: float = 250.0
var throw_damage: float = 120.0
var feed_damage: float = 300.0
## What gets through a Tug's shell from in front.
var shell_scale: float = 0.2
## Between two Tugs charging you.
var bump_seconds: float = 0.7
## How hard they knock you, in pixels a second, when she is in the air.
var shove_speed: float = 330.0
## Each Tug hanging on drags you to her this fast.
var drag_speed: float = 45.0
## A Gaffer's line drags you to her this fast.
var hook_speed: float = 70.0
## They run for this long when she dies, and take three times the damage.
var scatter_seconds: float = 8.0
## Swarm waiting at a feast, and the most it can hold once yours has run to it.
var feast_swarm: int = 24
var feast_most: int = 45
## The feast begins when you are this near on foot.
var feast_reach: float = 560.0
## The swarm has you this long before the next one can begin, unless you walk in on it.
var breather_seconds: float = 15.0
## She comes to it this long after.
var come_seconds: float = 5.0
## Between two bites she takes for herself.
var eat_seconds: float = 1.2
## All eaten, she listens this long before she screams.
var quiet_seconds: float = 3.0
## Each one she ate slows her by this share in the next hunt, up to the most.
var belly_slow: float = 0.015
var belly_slow_most: float = 0.4
## She gives up a hunt after this long.
var hunt_seconds: float = 25.0
## Find no feast for this long and she comes for you.
var patience_seconds: float = 45.0


static func from_dict(data: Dictionary) -> ShoalDef:
	var def := ShoalDef.new()
	DataSchema.apply(def, data)
	return def
