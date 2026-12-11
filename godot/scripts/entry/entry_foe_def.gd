class_name EntryFoeDef
extends RefCounted
## One kind of creature in the entry, from data/entry_foes/<id>.json (D2: the
## things living on the hulk, void-adapted, drawn from the raid's creature
## atlases and bursting into gore). It fires one bullet pattern every
## fire_every seconds while on screen; first_shot delays its first volley.
## Patterns: aimed (a fan of `bullets` across spread_degrees aimed at the
## ship), fan (the same, straight down), ring (evenly round, turning with
## its age), spiral (`bullets` arms turning spin_degrees a second).
## power_up_chance: the chance a kill drops a power-up (raised by threat);
## a wave's carrier always drops one.

const PATTERNS: Array[String] = ["none", "aimed", "fan", "ring", "spiral"]

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"sprite": { "type": TYPE_STRING },
	"health": { "type": TYPE_FLOAT, "min": 1.0, "max": 100000.0 },
	"radius": { "type": TYPE_FLOAT, "min": 2.0, "max": 64.0 },
	"speed": { "type": TYPE_FLOAT, "min": 5.0, "max": 1000.0 },
	"pattern": { "type": TYPE_STRING, "values": PATTERNS },
	"bullets": { "type": TYPE_INT, "min": 0.0, "max": 64.0 },
	"spread_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 360.0 },
	"bullet_speed": { "type": TYPE_FLOAT, "min": 10.0, "max": 1000.0 },
	"fire_every": { "type": TYPE_FLOAT, "min": 0.03, "max": 30.0 },
	"first_shot": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"spin_degrees": { "type": TYPE_FLOAT, "min": -720.0, "max": 720.0, "optional": true },
	"power_up_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
}

var id: String = ""
var name: String = ""
## The raid creature whose atlas draws it (data/enemies/<sprite>.json).
var sprite: String = ""
var health: float = 10.0
var radius: float = 10.0
var speed: float = 100.0
var pattern: String = "none"
var bullets: int = 0
var spread_degrees: float = 0.0
var bullet_speed: float = 120.0
var fire_every: float = 1.0
var first_shot: float = 0.5
var spin_degrees: float = 0.0
var power_up_chance: float = 0.0


static func from_dict(data: Dictionary) -> EntryFoeDef:
	var def := EntryFoeDef.new()
	DataSchema.apply(def, data)
	return def


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if data.get("pattern", "none") != "none" and int(data.get("bullets", 0)) < 1:
		problems.append("a foe with a pattern needs at least 1 bullet")
	if data.get("pattern", "") == "spiral" and float(data.get("spin_degrees", 0.0)) == 0.0:
		problems.append("a spiral needs a non-zero spin_degrees")
	return problems
