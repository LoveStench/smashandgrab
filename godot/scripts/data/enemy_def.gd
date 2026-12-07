class_name EnemyDef
extends RefCounted
## One enemy type from data/enemies/<id>.json.

const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"max_health": { "type": TYPE_FLOAT, "min": 1.0 },
	"radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 16.0 },
	"move_speed": { "type": TYPE_FLOAT, "min": 0.0 },
	"contact_damage": { "type": TYPE_FLOAT, "min": 0.0 },
	"attack_cooldown": { "type": TYPE_FLOAT, "min": 0.05 },
	"knockback_resist": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
}

var id: String = ""
var max_health: float = 1.0
var radius: float = 8.0
var move_speed: float = 0.0
var contact_damage: float = 0.0
var attack_cooldown: float = 1.0
var knockback_resist: float = 0.0


static func from_dict(data: Dictionary) -> EnemyDef:
	var def := EnemyDef.new()
	DataSchema.apply(def, data)
	return def
