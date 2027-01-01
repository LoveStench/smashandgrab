extends SceneTree
## Packs the takes from tools/gun_sounds/build.py (out/gun_sounds/) into one
## file per cue in assets/audio/guns/: a randomizer that never plays the same
## take twice running, each a little off in pitch and volume. Loops and tails
## are files of their own. Prints the volume each cue wants in cues.json.
## Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_gun_sounds.gd
## With `-- monster_sounds scorpion` after it, it packs out/monster_sounds/ (from
## tools/monster_sounds/build.py) into assets/audio/scorpion/ instead.

const RATE := 44100
const PCM := 0
const QOA := 2

var _out: String = "res://assets/audio/guns/"


func _init() -> void:
	var built: String = "gun_sounds"
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	if asked.size() == 2:
		built = asked[0]
		_out = "res://assets/audio/%s/" % asked[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var from: String = ProjectSettings.globalize_path("res://").path_join("../out/%s/" % built)
	for file: String in DirAccess.get_files_at(from):
		if file.get_extension() == "json":
			_pack(from, JSON.parse_string(FileAccess.get_file_as_string(from + file)))
	quit()


func _pack(from: String, recipe: Dictionary) -> void:
	var cue: String = recipe["cue"]
	var impact: bool = recipe.get("impact", false)
	var takes := AudioStreamRandomizer.new()
	takes.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	takes.random_pitch = 1.07 if impact else 1.025
	takes.random_volume_offset_db = 1.0 if impact else 0.5
	for k: int in int(recipe["takes"]):
		takes.add_stream(-1, _wav("%s%s_%d.wav" % [from, cue, k], QOA))
	_save(takes, cue)
	var gun: String = cue.trim_suffix("_shot")
	if recipe.get("loop", false):
		var loop: AudioStreamWAV = _wav(from + gun + "_loop.wav", PCM)
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * RATE)
		_save(loop, gun + "_loop")
	if recipe.get("tail", false):
		_save(_wav(from + gun + "_tail.wav", QOA), gun + "_tail")
	print("%s: volume_db %s" % [cue, recipe["volume_db"]])


func _wav(path: String, compress: int) -> AudioStreamWAV:
	return AudioStreamWAV.load_from_file(path, { "compress/mode": compress })


func _save(stream: AudioStream, file: String) -> void:
	var problem: Error = ResourceSaver.save(
		stream,
		_out + file + ".res",
		ResourceSaver.FLAG_COMPRESS,
	)
	if problem != OK:
		push_error("could not save %s: %s" % [file, error_string(problem)])
