extends MultiMeshInstance2D
## Draws the whole swarm in one MultiMesh draw call from SwarmSim's arrays
## (Stage 1 sandbox: one creature). Hit flash is a per-instance colour; the
## instance's variant picks a frame of the creature atlas.

const FLASH_COLOUR := Color(2.2, 2.2, 2.2)


func setup(capacity: int) -> void:
	material = SpriteBatch.variant_material(texture)
	multimesh = SpriteBatch.batch(texture.get_height(), capacity, true)


func sync(swarm: SwarmSim) -> void:
	multimesh.visible_instance_count = swarm.count
	for i: int in swarm.count:
		multimesh.set_instance_transform_2d(i, Transform2D(swarm.facings[i], swarm.positions[i]))
		multimesh.set_instance_color(i, FLASH_COLOUR if swarm.flash[i] > 0.0 else Color.WHITE)
		multimesh.set_instance_custom_data(i, Color(swarm.variants[i], 0, 0, 0))
