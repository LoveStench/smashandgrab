class_name CannonDef
extends RefCounted
## The launch cannon's numbers, from data/cannon.json (DESIGN §2, Drafts
## 43-45): the field of space the hulks sit in, the keyhole you see it
## through, how the mouse aims, and the 2 s hold to fire with its zoom and
## shake. Lengths are in screen pixels of the 960x540 view.

const SCHEMA := {
	"field_radius": { "type": TYPE_FLOAT, "min": 300.0, "max": 10000.0 },
	"keyhole_radius": { "type": TYPE_FLOAT, "min": 50.0, "max": 270.0 },
	"sensitivity": { "type": TYPE_FLOAT, "min": 0.05, "max": 10.0 },
	"hold_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 10.0 },
	"lock_speed": { "type": TYPE_FLOAT, "min": 0.5, "max": 100.0 },
	"charge_zoom": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"charge_shake": { "type": TYPE_FLOAT, "min": 0.0, "max": 40.0 },
	"event_radius": { "type": TYPE_FLOAT, "min": 10.0, "max": 400.0 },
	"small_radius": { "type": TYPE_FLOAT, "min": 10.0, "max": 400.0 },
	"hover_height": { "type": TYPE_FLOAT, "min": 0.1, "max": 1.0 },
	"small_orbit_min": { "type": TYPE_FLOAT, "min": 0.1, "max": 1.0 },
	"small_orbit_max": { "type": TYPE_FLOAT, "min": 0.1, "max": 1.0 },
	"stars": { "type": TYPE_INT, "min": 0.0, "max": 5000.0 },
	"open_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"fire_flash_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
}

var field_radius: float = 1500.0
var keyhole_radius: float = 250.0
## View pixels moved per pixel of mouse movement.
var sensitivity: float = 1.0
var hold_seconds: float = 2.0
## How fast the aim snaps to a hulk's centre while you hold (per second).
var lock_speed: float = 12.0
## Extra zoom and shake (pixels) at a full charge.
var charge_zoom: float = 0.12
var charge_shake: float = 6.0
## How far to each side of a hulk the reticle still counts as on it. Hulks are
## long, so above and below it is this share of that.
var event_radius: float = 150.0
var small_radius: float = 90.0
var hover_height: float = 0.55
## Small hulks sit this share of the field radius from the centre.
var small_orbit_min: float = 0.45
var small_orbit_max: float = 0.85
var stars: int = 900
## The fade in, and the white flash before the entry.
var open_seconds: float = 0.3
var fire_flash_seconds: float = 0.35


static func from_dict(data: Dictionary) -> CannonDef:
	var def := CannonDef.new()
	DataSchema.apply(def, data)
	return def


static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(data.get("small_orbit_min", 0.0)) > float(data.get("small_orbit_max", 1.0)):
		problems.append("small_orbit_min must not be above small_orbit_max")
	return problems
