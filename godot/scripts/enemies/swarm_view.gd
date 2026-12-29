extends MultiMeshInstance2D
## Draws the whole swarm in one MultiMesh draw call from SwarmSim's arrays
## (Stage 1 sandbox: one creature). Hit flash is a per-instance colour; the
## creature_atlas shader picks its look and plays its movement loop.

const FLASH_COLOUR := Color(2.2, 2.2, 2.2)

var _clock: float = 0.0


func setup(capacity: int, loop_fps: float) -> void:
	material = SpriteBatch.creature_material(texture, loop_fps)
	multimesh = SpriteBatch.batch(SpriteBatch.creature_frame(texture), capacity, true)


func _process(delta: float) -> void:
	_clock += delta
	if material != null:
		(material as ShaderMaterial).set_shader_parameter("clock", _clock)


func sync(swarm: SwarmSim) -> void:
	multimesh.visible_instance_count = swarm.count
	for i: int in swarm.count:
		multimesh.set_instance_transform_2d(i, Transform2D(swarm.facings[i], swarm.positions[i]))
		multimesh.set_instance_color(i, FLASH_COLOUR if swarm.flash[i] > 0.0 else Color.WHITE)
		multimesh.set_instance_custom_data(
			i,
			SpriteBatch.creature_custom(swarm.variants[i], swarm.ids[i], 1.0),
		)
