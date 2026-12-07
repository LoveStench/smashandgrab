extends Node2D
## Draws every live projectile from ProjectileSim in one _draw pass.

@export var style_textures: Array[Texture2D] = []

var _sim: ProjectileSim


func sync(sim: ProjectileSim) -> void:
	_sim = sim
	queue_redraw()


func _draw() -> void:
	if _sim == null:
		return
	for i: int in _sim.count:
		var texture: Texture2D = style_textures[_sim.styles[i]]
		draw_set_transform(_sim.positions[i], _sim.velocities[i].angle())
		draw_texture(texture, -texture.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)
