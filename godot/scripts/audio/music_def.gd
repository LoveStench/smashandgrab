class_name MusicDef
extends RefCounted
## Background music, from data/music.json: the tracks (a stream and a
## volume each) and which track plays in each game flow state (title,
## mothership, entry, raid, pod). Space plays everywhere but the hulk.

const SCHEMA := {
	"fade_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"tracks": { "type": TYPE_DICTIONARY },
	"states": { "type": TYPE_DICTIONARY },
}

var fade_seconds: float = 1.5
## Track id -> stream path.
var streams: Dictionary[String, String] = { }
## Track id -> volume in dB.
var volumes: Dictionary[String, float] = { }
## Flow state name (lower case) -> track id.
var states: Dictionary[String, String] = { }


static func from_dict(data: Dictionary) -> MusicDef:
	var def := MusicDef.new()
	def.fade_seconds = float(data.get("fade_seconds", 1.5))
	var tracks: Dictionary = data.get("tracks", { })
	for id: String in tracks:
		var track: Dictionary = tracks[id]
		def.streams[id] = str(track.get("stream", ""))
		def.volumes[id] = float(track.get("volume_db", 0.0))
	var state_map: Dictionary = data.get("states", { })
	for state: String in state_map:
		def.states[state] = str(state_map[state])
	return def


## The track for a flow state ("" for silence or an unknown state).
func track_for(state_name: String) -> String:
	return states.get(state_name.to_lower(), "")


## Every flow state names a known track; every track has a stream that exists.
static func cross_check(data: Dictionary, state_names: PackedStringArray) -> PackedStringArray:
	var problems := PackedStringArray()
	var tracks: Dictionary = data.get("tracks", { })
	for id: String in tracks:
		var stream: String = str((tracks[id] as Dictionary).get("stream", ""))
		if not ResourceLoader.exists(stream):
			problems.append("track '%s' stream %s does not exist" % [id, stream])
	var states: Dictionary = data.get("states", { })
	for state: String in state_names:
		if not states.has(state):
			problems.append("state '%s' has no track" % state)
		elif not tracks.has(str(states[state])):
			problems.append("state '%s' plays '%s', which is not a track" % [state, states[state]])
	return problems


## The flow states, lower case, as music.json names them.
static func flow_state_names() -> PackedStringArray:
	var names := PackedStringArray()
	for key: String in GameFlow.State.keys():
		names.append(key.to_lower())
	return names
