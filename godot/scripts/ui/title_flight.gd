class_name TitleFlight
extends TitleBackdrop
## CONTINUE and NEW GAME: the title flies into the ritual's ring and fades to the
## deck, which is already there and live underneath. It frees itself.

const SECONDS := 0.55
const FADE := 0.25

var _age: float = 0.0


## `from` is the title's own clock, so nothing jumps.
static func begin(over: Node, from: float) -> TitleFlight:
	var made := TitleFlight.new()
	made.time = from
	made.size = SpacePicture.SCREEN
	over.add_child(made)
	return made


func _process(delta: float) -> void:
	_age += delta
	push = clampf(_age / SECONDS, 0.0, 1.0)
	modulate.a = 1.0 - clampf((_age - SECONDS) / FADE, 0.0, 1.0)
	super(delta)
	if _age >= SECONDS + FADE:
		queue_free()
