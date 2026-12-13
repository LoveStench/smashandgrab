class_name MusicPlayer
extends Node
## Plays the background music (data/music.json) and crossfades when the
## track changes. Asking for the track already playing changes nothing, so
## going from the mothership to the entry keeps the space music going.

signal track_started(id: String)

var def: MusicDef
var current: String = ""

var _player: AudioStreamPlayer


func setup(music_def: MusicDef) -> void:
	def = music_def
	process_mode = Node.PROCESS_MODE_ALWAYS


## Plays the track for a flow state (lower case name).
func play_for_state(state_name: String) -> void:
	play(def.track_for(state_name) if def != null else "")


## Crossfades to track `id` ("" fades to silence).
func play(id: String) -> void:
	if id == current or def == null:
		return
	current = id
	_fade_out(_player)
	_player = null
	if id == "" or not def.streams.has(id):
		return
	var stream: AudioStream = load(def.streams[id])
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	_player.volume_db = -60.0 if def.fade_seconds > 0.0 else def.volumes[id]
	add_child(_player)
	_player.play()
	if def.fade_seconds > 0.0:
		create_tween().tween_property(_player, "volume_db", def.volumes[id], def.fade_seconds)
	track_started.emit(id)


func is_playing() -> bool:
	return _player != null and _player.playing


func _fade_out(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	if def.fade_seconds <= 0.0:
		player.queue_free()
		return
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", -60.0, def.fade_seconds)
	tween.tween_callback(player.queue_free)
