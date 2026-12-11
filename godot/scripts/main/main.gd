extends Node
## Root scene. Owns the game screen and puts the starting content into it.
## A raid started here plays generated levels (Stage 4); tests and probes
## instantiate the raid scene themselves and get the test level.

@export var start_scene: PackedScene
@export var generated_levels: bool = true

@onready var _game_screen: GameScreen = $GameScreen


func _ready() -> void:
	if start_scene == null:
		return
	var content: Node = start_scene.instantiate()
	if content is RaidLevel:
		(content as RaidLevel).generated = generated_levels
	_game_screen.show_content(content)
