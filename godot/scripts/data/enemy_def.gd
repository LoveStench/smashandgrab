class_name EnemyDef
extends RefCounted
## One enemy type from data/enemies/<id>.json. Movement field and behaviour
## pick how the swarm moves it; ranged fields are only used (and required by
## the lint) for behaviour "hold_at_range".

const FIELDS: Array[String] = ["ground", "air"]
const BEHAVIOURS: Array[String] = ["chase", "hold_at_range"]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"max_health": { "type": TYPE_FLOAT, "min": 1.0 },
	"radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 24.0 },
	"move_speed": { "type": TYPE_FLOAT, "min": 0.0 },
	"contact_damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"attack_cooldown": { "type": TYPE_FLOAT, "min": 0.05 },
	"knockback_resist": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"field": { "type": TYPE_STRING, "values": FIELDS },
	"behaviour": { "type": TYPE_STRING, "values": BEHAVIOURS },
	"variants": { "type": TYPE_INT, "min": 1.0, "max": 3.0 },
	"threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"gibs": { "type": TYPE_INT, "min": 0.0, "max": 8.0 },
	"bulkhead_bash": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"attack_range": { "type": TYPE_FLOAT, "min": 0.0, "max": 640.0, "optional": true },
	"shot_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 900.0, "optional": true },
	"shot_damage": { "type": TYPE_FLOAT, "min": 0.0, "max": 200.0, "optional": true },
	"fire_interval": { "type": TYPE_FLOAT, "min": 0.1, "max": 20.0, "optional": true },
	"windup": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"shot_radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 24.0, "optional": true },
}
const RANGED_FIELDS: Array[String] = ["attack_range", "shot_speed", "shot_damage", "fire_interval"]

var id: String = ""
var max_health: float = 1.0
var radius: float = 8.0
var move_speed: float = 0.0
var contact_damage: float = 0.0
var attack_cooldown: float = 1.0
var knockback_resist: float = 0.0
## "ground" walks the ground field (gaps block it); "air" flies the air field.
var field: String = "ground"
## "chase" walks into contact; "hold_at_range" stops at attack_range with line of sight and shoots.
var behaviour: String = "chase"
## Looks only (same stats); rolled from the level seed.
var variants: int = 1
## Points added to the threat thermometer (0-100) per kill.
var threat: float = 0.0
## Chunks of the creature thrown into the gore on death.
var gibs: int = 0
## Damage to a closed bulkhead per contact attack, as a multiple of contact_damage.
var bulkhead_bash: float = 1.0
var attack_range: float = 0.0
var shot_speed: float = 0.0
var shot_damage: float = 0.0
var fire_interval: float = 1.0
## Seconds of tell before each shot.
var windup: float = 0.0
## Enemy shot size (hit radius, pixels); the sprite scales to match.
var shot_radius: float = 4.0


static func from_dict(data: Dictionary) -> EnemyDef:
	var def := EnemyDef.new()
	DataSchema.apply(def, data)
	return def


func flies() -> bool:
	return field == "air"


func is_ranged() -> bool:
	return behaviour == "hold_at_range"


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if data.get("behaviour", "") == "hold_at_range":
		for field_name: String in RANGED_FIELDS:
			if float(data.get(field_name, 0.0)) <= 0.0:
				problems.append("behaviour 'hold_at_range' needs '%s' above 0" % field_name)
	return problems
