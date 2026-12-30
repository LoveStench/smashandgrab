extends Node2D
## Plays the sound for each cue on CueBus, positioned in the world. Each cue
## gets at most max_voices players and a minimum gap (data/cues.json), so the
## swarm shares a handful of voices. Held guns loop and ring out (CueSustain).

signal sound_started(id: StringName)

const MAX_DISTANCE := 900.0

## Deaf to every cue: a raid being built under the launch, which has its own pool.
var muted: bool = false

var _cues: Dictionary[String, CueDef] = { }
## By path.
var _streams: Dictionary[String, AudioStream] = { }
var _voices: Dictionary[String, Array] = { }
var _throttle := CueThrottle.new()
var _sustain := CueSustain.new()
## Loop and tail players, by stream path.
var _held: Dictionary[String, AudioStreamPlayer2D] = { }
## Where each cue last sounded.
var _at: Dictionary[String, Vector2] = { }
## Seconds of game time, so recordings slower than real time sound right.
var _clock: float = 0.0


func _ready() -> void:
	_cues = CueDef.shared().duplicate()
	for id: String in _cues:
		for path: String in [_cues[id].stream, _cues[id].loop, _cues[id].tail]:
			if path != "":
				_streams[path] = load(path)
		_voices[id] = []


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


func _on_cue(id: StringName, at: Vector2, _direction: Vector2) -> void:
	var key := String(id)
	if muted or not _cues.has(key):
		return
	var cue: CueDef = _cues[key]
	if _voices.has(cue.stops):
		for playing: AudioStreamPlayer2D in _voices[cue.stops]:
			playing.stop()
	if _sustain.shot(cue, _clock):
		_hold_loop(cue, at)
		sound_started.emit(id)
		return
	if not _throttle.allow(cue, _clock, _active(key)):
		return
	var player: AudioStreamPlayer2D = _voice(cue)
	_at[key] = at
	player.global_position = at
	player.play()
	_voices[key].erase(player)
	_voices[key].append(player) # Oldest first.
	sound_started.emit(id)


func _process(delta: float) -> void:
	_clock += delta
	for cue: CueDef in _sustain.ended(_clock):
		_let_go(cue)


func _hold_loop(cue: CueDef, at: Vector2) -> void:
	if not _held.has(cue.loop):
		_held[cue.loop] = _player(cue, cue.loop)
	var player: AudioStreamPlayer2D = _held[cue.loop]
	_at[cue.id] = at
	player.global_position = at
	if not player.playing:
		player.play()


## A burst is over: the loop stops and the tail rings out.
func _let_go(cue: CueDef) -> void:
	if _held.has(cue.loop):
		_held[cue.loop].stop()
	if cue.tail == "":
		return
	if not _held.has(cue.tail):
		_held[cue.tail] = _player(cue, cue.tail)
	_held[cue.tail].global_position = _at.get(cue.id, Vector2.ZERO)
	_held[cue.tail].play()


func _active(key: String) -> int:
	var playing: int = 0
	for player: AudioStreamPlayer2D in _voices[key]:
		if player.playing:
			playing += 1
	return playing


## A silent voice, a new one, or the oldest if every voice is busy.
func _voice(cue: CueDef) -> AudioStreamPlayer2D:
	for player: AudioStreamPlayer2D in _voices[cue.id]:
		if not player.playing:
			return player
	if _voices[cue.id].size() >= cue.max_voices:
		return _voices[cue.id][0]
	var player: AudioStreamPlayer2D = _player(cue, cue.stream)
	_voices[cue.id].append(player)
	return player


func _player(cue: CueDef, stream: String) -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	player.stream = _streams[stream]
	player.volume_db = cue.volume_db
	player.max_distance = cue.reach if cue.reach > 0.0 else MAX_DISTANCE
	player.bus = StringName(cue.bus) if cue.bus != "" else Settings.EFFECTS
	add_child(player)
	return player
