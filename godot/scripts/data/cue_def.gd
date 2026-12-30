class_name CueDef
extends RefCounted
## One feedback cue from data/cues.json: the sound it plays and how often.
## Visual effects for a cue are keyed by the same id (see CueEffects).

const SCHEMA := {
	"stream": { "type": TYPE_STRING },
	"volume_db": { "type": TYPE_FLOAT, "min": -60.0, "max": 12.0 },
	"max_voices": { "type": TYPE_INT, "min": 1.0, "max": 16.0 },
	"min_interval": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"stops": { "type": TYPE_STRING, "optional": true },
	"bus": { "type": TYPE_STRING, "values": ["Guns", "Impacts"], "optional": true },
	"steal": { "type": TYPE_BOOL, "optional": true },
	"reach": { "type": TYPE_FLOAT, "min": 50.0, "max": 2000.0, "optional": true },
	"loop": { "type": TYPE_STRING, "optional": true },
	"tail": { "type": TYPE_STRING, "optional": true },
	"hold": { "type": TYPE_FLOAT, "min": 0.02, "max": 2.0, "optional": true },
}

var id: String = ""
var stream: String = ""
var volume_db: float = 0.0
var max_voices: int = 1
var min_interval: float = 0.0
## A cue whose sound this one cuts off when it plays ("" for none): letting
## go of the cannon stops its charge whine (Stage 7a).
var stops: String = ""
## The bus it plays on ("" for Effects).
var bus: String = ""
## With every voice busy, cut the oldest off instead of staying silent.
var steal: bool = false
## How far off it can be heard, in pixels (0 for the pool's usual reach).
var reach: float = 0.0
## Held fire (CueSustain): what loops through it, what rings out after it, and
## the longest gap between shots, in seconds, that still counts as held.
var loop: String = ""
var tail: String = ""
var hold: float = 0.0

static var _shared: Dictionary[String, CueDef] = { }


static func from_dict(cue_id: String, data: Dictionary) -> CueDef:
	var def := CueDef.new()
	def.id = cue_id
	DataSchema.apply(def, data)
	return def


## What is wrong with a cue's sounds, beyond the schema.
static func check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in ["stream", "loop", "tail"]:
		var path: String = str(data.get(field, ""))
		if path != "" and not ResourceLoader.exists(path):
			problems.append("%s %s does not exist" % [field, path])
	if data.has("hold") != (data.has("loop") or data.has("tail")):
		problems.append("has 'hold' without a 'loop' or 'tail', or the other way round")
	return problems


## The table as it was first read: each audio pool needs it, and one is made at
## every change of screen.
static func shared() -> Dictionary[String, CueDef]:
	if _shared.is_empty():
		_shared = load_all()
	return _shared


## Loads every cue from data/cues.json, keyed by id.
static func load_all() -> Dictionary[String, CueDef]:
	var errors := PackedStringArray()
	var table: Dictionary = GameData.read_json(GameData.ROOT + "cues.json", errors)
	var cues: Dictionary[String, CueDef] = { }
	for cue_id: String in table:
		cues[cue_id] = from_dict(cue_id, table[cue_id])
	if not errors.is_empty():
		push_error("\n".join(errors))
	return cues
