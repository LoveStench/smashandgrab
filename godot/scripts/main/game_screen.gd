class_name GameScreen
extends SubViewportContainer
## Renders the game at a fixed 960x540 and scales it to fill the window.
## Whole-number scales are pixel-exact; fractional ones (1440p) use the
## sharp-bilinear shader so pixels stay crisp without uneven widths.
## Input reaches the game viewport through this container.

signal fit_changed(scale: float)

const SOURCE_SIZE := Vector2i(960, 540)

var current_scale: float = 0.0

@onready var _viewport: SubViewport = $GameViewport


func _ready() -> void:
	_viewport.size = SOURCE_SIZE
	size = Vector2(SOURCE_SIZE)
	pivot_offset = Vector2.ZERO
	get_viewport().size_changed.connect(refit)
	refit()


## Replaces whatever the game viewport shows with `content`. The container
## and its viewport always run (a paused container stops passing input on, so
## the pause menu could never be closed); the content pauses as usual. `keep`,
## if given, is staged content that stays for the next time.
func show_content(content: Node, keep: Node = null) -> void:
	for child: Node in _viewport.get_children():
		if child != content and child != keep:
			child.queue_free()
	if content.process_mode == Node.PROCESS_MODE_INHERIT:
		content.process_mode = Node.PROCESS_MODE_PAUSABLE
	if content.get_parent() != _viewport:
		_viewport.add_child(content)


## Adds `content` under what is showing, ready for show_content to swap to
## without building anything.
func stage_content(content: Node) -> void:
	_viewport.add_child(content)
	_viewport.move_child(content, 0)


## Recomputes scale and position from the parent viewport size.
func refit() -> void:
	var window_size := Vector2i(get_viewport().get_visible_rect().size)
	var fit: Rect2 = ScreenFit.fit_rect(window_size, SOURCE_SIZE)
	current_scale = ScreenFit.scale_for(window_size, SOURCE_SIZE)
	position = fit.position
	scale = Vector2.ONE * current_scale
	(material as ShaderMaterial).set_shader_parameter("scale", current_scale)
	fit_changed.emit(current_scale)
