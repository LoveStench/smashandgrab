extends Node
## Root scene. Owns the game screen and puts the starting content into it.

@export var start_scene: PackedScene

@onready var _game_screen: GameScreen = $GameScreen


func _ready() -> void:
	if start_scene != null:
		_game_screen.show_content(start_scene.instantiate())
