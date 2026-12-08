class_name EnemyShotView
extends MultiMeshInstance2D
## Draws every enemy shot in one MultiMesh, on the top layer of the raid
## (above enemies, gore and loot) in the reserved enemy-fire magenta, each
## scaled to its hit radius.


func setup(capacity: int) -> void:
	multimesh = SpriteBatch.batch(texture.get_width(), capacity)


func sync(shots: EnemyShotSim) -> void:
	multimesh.visible_instance_count = shots.count
	for i: int in shots.count:
		var scale: float = shots.radii[i] * 2.0 / texture.get_width()
		var xf := Transform2D(0.0, Vector2(scale, scale), 0.0, shots.positions[i])
		multimesh.set_instance_transform_2d(i, xf)
		multimesh.set_instance_color(i, Color.WHITE)
