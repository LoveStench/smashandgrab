extends MultiMeshInstance2D
## Draws the whole swarm in one MultiMesh draw call from SwarmSim's arrays.
## Hit flash is a per-instance colour.

const SPRITE_SIZE := 32.0
const FLASH_COLOUR := Color(2.2, 2.2, 2.2)


func setup(capacity: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.mesh = _quad(SPRITE_SIZE)
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	multimesh = mm


func sync(swarm: SwarmSim) -> void:
	multimesh.visible_instance_count = swarm.count
	for i: int in swarm.count:
		multimesh.set_instance_transform_2d(i, Transform2D(swarm.facings[i], swarm.positions[i]))
		multimesh.set_instance_color(i, FLASH_COLOUR if swarm.flash[i] > 0.0 else Color.WHITE)


static func _quad(size: float) -> ArrayMesh:
	var h: float = size * 0.5
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array(
		[Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]
	)
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
