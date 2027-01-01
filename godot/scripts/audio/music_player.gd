class_name MusicPlayer
extends Node
## Plays the background music (data/music.json). Changing flow state
## crossfades; asking for the track already playing changes nothing. A track
## with start cues waits in silence and cuts in at full volume, with the old
## track cut off, on the frame its cue plays (the raid music as the ship
## crashes into the level). A track with an intro plays it once, then its loop forever,
## seamlessly (AudioStreamInteractive).

signal track_started(id: String)

## The Scorpion roars and the music stops dead; the hunt's own music starts as it comes in,
## and the raid's comes back when it goes or dies.
const HUSHED_BY: Array[StringName] = [&"her_scream"]
const BACK_AFTER: Array[StringName] = [&"her_leaves", &"her_dies"]
const HUSH_SECONDS := 0.12
const BACK_SECONDS := 1.5
const SILENT := -60.0
## Each hunt in a raid plays this much faster and higher than the one before, up to a point.
const FASTER := 0.06
const FASTEST := 1.12

var def: MusicDef
var current: String = ""

var _player: AudioStreamPlayer
## The track fading out while the next waits for its cue.
var _leaving: AudioStreamPlayer
var _hushed: bool = false
## The music over the silenced music, and how many times it has played in this raid.
var _over: AudioStreamPlayer
var _hunts: int = 0


func setup(music_def: MusicDef) -> void:
	def = music_def
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


## The music for a flow state (lower case name).
func play_for_state(state_name: String) -> void:
	if def == null:
		return
	_hush(false)
	_hunts = 0
	var id: String = def.track_for(state_name)
	if id == current:
		return
	if def.waits_for_cue(id):
		_fade_out(_player)
		_leaving = _player
		_player = null
		current = ""
		return
	play(id)


## Crossfades to track `id` ("" fades to silence).
func play(id: String) -> void:
	if id == current or def == null:
		return
	_fade_out(_player)
	_start(id, def.fade_seconds)


func is_playing() -> bool:
	return _player != null and _player.playing


func _on_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	if def != null:
		cut_to(def.track_started_by(String(id)))
		_play_over(def.track_over_by(String(id)))
	if HUSHED_BY.has(id):
		_hush(true)
	elif BACK_AFTER.has(id):
		_hush(false)


## Starts track `id` at full volume over the silenced music.
func _play_over(id: String) -> void:
	if id == "":
		return
	_stop_over()
	_hush(true)
	_over = AudioStreamPlayer.new()
	_over.stream = build_stream(def, id)
	_over.volume_db = def.volumes[id]
	_over.pitch_scale = minf(1.0 + FASTER * _hunts, FASTEST)
	_over.bus = Settings.MUSIC
	_hunts += 1
	add_child(_over)
	_over.play()


func _stop_over() -> void:
	if _over == null:
		return
	var tween: Tween = create_tween()
	tween.tween_property(_over, "volume_db", SILENT, BACK_SECONDS * 0.5)
	tween.tween_callback(_over.queue_free)
	_over = null


func _hush(hushed: bool) -> void:
	if not hushed:
		_stop_over()
	if hushed == _hushed:
		return
	_hushed = hushed
	if _player == null:
		return
	var to: float = SILENT if hushed else def.volumes[current]
	var seconds: float = HUSH_SECONDS if hushed else BACK_SECONDS
	create_tween().tween_property(_player, "volume_db", to, seconds)


## Cuts straight to track `id` at full volume, the old track cut off (the
## crash into the level). Nothing if it is already playing or unknown.
func cut_to(id: String) -> void:
	if def == null or id == "" or id == current or not def.streams.has(id):
		return
	if _player != null:
		_player.queue_free()
	if is_instance_valid(_leaving):
		_leaving.queue_free()
	_leaving = null
	_start(id, 0.0)


func _start(id: String, fade: float) -> void:
	current = id
	_player = null
	if id == "" or not def.streams.has(id):
		return
	_player = AudioStreamPlayer.new()
	_player.stream = build_stream(def, id)
	_player.volume_db = -60.0 if fade > 0.0 else def.volumes[id]
	_player.bus = Settings.MUSIC
	add_child(_player)
	_player.play()
	if fade > 0.0:
		create_tween().tween_property(_player, "volume_db", def.volumes[id], fade)
	track_started.emit(id)


func _fade_out(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	if def.fade_seconds <= 0.0:
		player.queue_free()
		return
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", -60.0, def.fade_seconds)
	tween.tween_callback(player.queue_free)


## The track's stream: its loop, looping; with an intro, the intro once then
## the loop.
static func build_stream(music_def: MusicDef, id: String) -> AudioStream:
	var loop: AudioStream = looping(load(music_def.streams[id]))
	if not music_def.intros.has(id):
		return loop
	var both := AudioStreamInteractive.new()
	both.clip_count = 2
	both.set_clip_stream(0, load(music_def.intros[id]))
	both.set_clip_auto_advance(0, AudioStreamInteractive.AUTO_ADVANCE_ENABLED)
	both.set_clip_auto_advance_next_clip(0, 1)
	both.set_clip_stream(1, loop)
	both.initial_clip = 0
	return both


## Sets a stream to loop end to end.
static func looping(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return stream
