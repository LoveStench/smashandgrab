extends Node2D
## Plays the sound for each cue on CueBus, positioned in the world. Each cue
## gets at most max_voices players and a minimum gap (data/cues.json), so the
## swarm shares a handful of voices.

signal sound_started(id: StringName)

const MAX_DISTANCE := 900.0

var _cues: Dictionary[String, CueDef] = { }
var _streams: Dictionary[String, AudioStream] = { }
var _voices: Dictionary[String, Array] = { }
var _throttle := CueThrottle.new()


func _ready() -> void:
	_cues = CueDef.load_all()
	for id: String in _cues:
		_streams[id] = load(_cues[id].stream)
		_voices[id] = []


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


func _on_cue(id: StringName, at: Vector2, _direction: Vector2) -> void:
	var key := String(id)
	if not _cues.has(key):
		return
	var cue: CueDef = _cues[key]
	if _voices.has(cue.stops):
		for playing: AudioStreamPlayer2D in _voices[cue.stops]:
			playing.stop()
	var now: float = Time.get_ticks_msec() / 1000.0
	if not _throttle.allow(cue, now, _active(key)):
		return
	var player: AudioStreamPlayer2D = _idle_voice(cue)
	player.global_position = at
	player.play()
	sound_started.emit(id)


func _active(key: String) -> int:
	var playing: int = 0
	for player: AudioStreamPlayer2D in _voices[key]:
		if player.playing:
			playing += 1
	return playing


func _idle_voice(cue: CueDef) -> AudioStreamPlayer2D:
	for player: AudioStreamPlayer2D in _voices[cue.id]:
		if not player.playing:
			return player
	var player := AudioStreamPlayer2D.new()
	player.stream = _streams[cue.id]
	player.volume_db = cue.volume_db
	player.max_distance = MAX_DISTANCE
	player.bus = Settings.EFFECTS
	add_child(player)
	_voices[cue.id].append(player)
	return player
