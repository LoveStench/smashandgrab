class_name MusicDef
extends RefCounted
## Background music, from data/music.json: the tracks and which track plays
## in each game flow state (title, mothership, entry, raid, pod). A track is
## a looping stream with an optional intro played once first. A track with
## `start_cues` waits in silence until one of those cues plays, then cuts in
## at full volume on that frame: the raid music starts the moment the ship
## crashes into the level (owner, 2026-12-24). A track with `over_cues` plays in place
## of the music, which keeps its place in silence, while something hunts you.

const SCHEMA := {
	"fade_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"tracks": { "type": TYPE_DICTIONARY },
	"states": { "type": TYPE_DICTIONARY },
}

var fade_seconds: float = 1.5
## Track id -> looping stream path.
var streams: Dictionary[String, String] = { }
## Track id -> intro stream path (played once before the loop).
var intros: Dictionary[String, String] = { }
## Track id -> volume in dB.
var volumes: Dictionary[String, float] = { }
## Track id -> cue ids that start it.
var start_cues: Dictionary[String, PackedStringArray] = { }
## Track id -> cue ids that play it over the silenced music.
var over_cues: Dictionary[String, PackedStringArray] = { }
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
		if track.has("intro"):
			def.intros[id] = str(track["intro"])
		if track.has("start_cues"):
			def.start_cues[id] = PackedStringArray(track["start_cues"])
		if track.has("over_cues"):
			def.over_cues[id] = PackedStringArray(track["over_cues"])
	var state_map: Dictionary = data.get("states", { })
	for state: String in state_map:
		def.states[state] = str(state_map[state])
	return def


## The track for a flow state ("" for silence or an unknown state).
func track_for(state_name: String) -> String:
	return states.get(state_name.to_lower(), "")


## The track a cue starts ("" if none).
func track_started_by(cue_id: String) -> String:
	return _track_of(start_cues, cue_id)


## The track a cue plays over the music ("" if none).
func track_over_by(cue_id: String) -> String:
	return _track_of(over_cues, cue_id)


static func _track_of(by_cue: Dictionary[String, PackedStringArray], cue_id: String) -> String:
	for id: String in by_cue:
		if by_cue[id].has(cue_id):
			return id
	return ""


func waits_for_cue(id: String) -> bool:
	return start_cues.has(id) and not start_cues[id].is_empty()


## Every flow state names a known track; every stream exists; start cues
## are real cues.
static func cross_check(
	data: Dictionary,
	state_names: PackedStringArray,
	cue_ids: PackedStringArray,
) -> PackedStringArray:
	var problems := PackedStringArray()
	var tracks: Dictionary = data.get("tracks", { })
	for id: String in tracks:
		var track: Dictionary = tracks[id]
		for field: String in ["stream", "intro"]:
			if field == "intro" and not track.has("intro"):
				continue
			var path: String = str(track.get(field, ""))
			if not ResourceLoader.exists(path):
				problems.append("track '%s' %s %s does not exist" % [id, field, path])
		for cue: Variant in track.get("start_cues", []) + track.get("over_cues", []):
			if not cue_ids.has(str(cue)):
				problems.append("track '%s' start cue '%s' is not a cue" % [id, cue])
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
