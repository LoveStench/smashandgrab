extends Node
## Global bus for feedback cues (sound and visual effect, keyed by cue id from
## data/cues.json). Gameplay code calls CueBus.play(); the audio pool and the
## effects layer listen. Tests watch the `cue` signal to check a cue fired.

signal cue(id: StringName, at: Vector2, direction: Vector2)


func play(id: StringName, at: Vector2 = Vector2.ZERO, direction: Vector2 = Vector2.ZERO) -> void:
	cue.emit(id, at, direction)
