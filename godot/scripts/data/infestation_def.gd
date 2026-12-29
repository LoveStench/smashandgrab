class_name InfestationDef
extends RefCounted
## One kind of infested hulk (DESIGN §8, Draft 68), from "kinds" in
## data/infestations.json: far more of one creature, asleep and arriving, and
## more in every drop for it. It works by changing a copy of the hulk's
## difficulty, so waves, the horde and the readouts all follow.

const SCHEMA := {
	"name": { "type": TYPE_STRING },
	"creature": { "type": TYPE_STRING },
	"tip": { "type": TYPE_STRING },
	"color": { "type": TYPE_STRING, "optional": true },
	"share": { "type": TYPE_FLOAT, "min": 0.01, "max": 0.95 },
	"sleepers": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"from_danger": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
	"rate": { "type": TYPE_FLOAT, "min": 0.1, "max": 3.0 },
	"crowd": { "type": TYPE_FLOAT, "min": 0.1, "max": 3.0 },
	"pay": { "type": TYPE_FLOAT, "min": 1.0, "max": 5.0 },
}

var id: String = ""
## What the LAUNCH BAY card and the raid call it, and what the LAUNCH BAY says of it.
var name: String = ""
var tip: String = ""
var creature: String = ""
## The specks round the hulk, seen from the cannon.
var color: String = "d8483e"
## Its share of what arrives (0-1), and of what sleeps here.
var share: float = 0.5
var sleepers: float = 0.5
## Only hulks with at least this much danger can have it.
var from_danger: int = 0
## Times the difficulty's own arrival rate, crowd and loot.
var rate: float = 1.0
var crowd: float = 1.0
var pay: float = 1.0


static func from_dict(kind_id: String, data: Dictionary) -> InfestationDef:
	var def := InfestationDef.new()
	DataSchema.apply(def, data)
	def.id = kind_id
	return def


## `base` with this creature through it (the data's own is not changed).
func applied(base: DifficultyDef) -> DifficultyDef:
	var made: DifficultyDef = base.copy()
	made.arrivals = _mixed(base.arrivals)
	made.tough_arrivals = _mixed(base.tough_arrivals)
	made.spawn_scale *= rate
	made.crowd *= crowd
	made.loot_amount *= pay
	if not made.may_sleep(creature):
		made.sleeper_kinds = base.sleeper_kinds + [creature]
	return made


## `mix` (id -> weight) with this creature at its share of the whole.
func _mixed(mix: Dictionary) -> Dictionary:
	var out: Dictionary = mix.duplicate()
	out.erase(creature)
	var rest: float = 0.0
	for other: String in out:
		rest += float(out[other])
	out[creature] = rest * share / (1.0 - share) if rest > 0.0 else 1.0
	return out
