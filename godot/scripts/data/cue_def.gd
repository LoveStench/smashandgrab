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
}

var id: String = ""
var stream: String = ""
var volume_db: float = 0.0
var max_voices: int = 1
var min_interval: float = 0.0
## A cue whose sound this one cuts off when it plays ("" for none): letting
## go of the cannon stops its charge whine (Stage 7a).
var stops: String = ""


static func from_dict(cue_id: String, data: Dictionary) -> CueDef:
	var def := CueDef.new()
	def.id = cue_id
	DataSchema.apply(def, data)
	return def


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
