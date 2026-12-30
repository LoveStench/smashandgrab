class_name EntryDef
extends RefCounted
## The launch from data/entry.json (DESIGN §2-§3, Draft 50): the cannon fires
## and the drop ship rams straight into the hulk's hull. No bullet hell. The
## beats run into each other with no cut or flash (owner, Draft 104): clear of
## the barrel, the flight with the hulk growing ahead, "PREPARE FOR INSERTION"
## with the overdrive, the hull plating rushing up, the impact. The raid's dock landing follows.
## Shake is in screen pixels at full strength; debris counts are the
## impact's sparks and hull shards.

const SCHEMA := {
	"clear_seconds": { "type": TYPE_FLOAT, "min": 0.05, "max": 3.0 },
	"flight_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 10.0 },
	"warning_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"rush_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"impact_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"freeze_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.5 },
	"flight_shake": { "type": TYPE_FLOAT, "min": 0.0, "max": 32.0 },
	"burn_shake": { "type": TYPE_FLOAT, "min": 0.0, "max": 32.0 },
	"rush_shake": { "type": TYPE_FLOAT, "min": 0.0, "max": 32.0 },
	"impact_shake": { "type": TYPE_FLOAT, "min": 0.0, "max": 48.0 },
	"sparks": { "type": TYPE_INT, "min": 0.0, "max": 400.0 },
	"shards": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
}

## Out of the barrel, on the view the cannon left.
var clear_seconds: float = 0.05
var flight_seconds: float = 1.0
var warning_seconds: float = 0.5
var rush_seconds: float = 0.3
var impact_seconds: float = 0.3
## The first moment of the impact holds still (a hit-stop).
var freeze_seconds: float = 0.04
## Shake at the end of the flight (it builds from nothing).
var flight_shake: float = 3.0
## Shake as the afterburners catch, gone in a moment.
var burn_shake: float = 9.0
## Shake through the overdrive and the hull rush.
var rush_shake: float = 6.0
## Shake as the ship hits, fading out over the impact.
var impact_shake: float = 16.0
var sparks: int = 90
var shards: int = 18


static func from_dict(data: Dictionary) -> EntryDef:
	var def := EntryDef.new()
	DataSchema.apply(def, data)
	return def


## The whole launch, from the barrel to the impact's end.
func total_seconds() -> float:
	return clear_seconds + flight_seconds + warning_seconds + rush_seconds + impact_seconds
