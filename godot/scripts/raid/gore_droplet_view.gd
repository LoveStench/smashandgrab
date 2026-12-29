extends MultiMeshInstance2D
## Draws GoreSim's flying droplets in one MultiMesh, above the swarm: round
## blobs stretched along their flight, deep red (or milk green) with a near-black border (art bible
## fx_gore_droplet).

const DISC_SIZE := 16
const RIM_SHADER := preload("res://resources/shaders/droplet_rim.gdshader")


func setup(capacity: int) -> void:
	multimesh = GoreQuad.multimesh(capacity)
	texture = GoreQuad.disc_texture(DISC_SIZE)
	var rim := ShaderMaterial.new()
	rim.shader = RIM_SHADER
	rim.set_shader_parameter("rim_colour", RaidPalette.BLOOD_RIM)
	material = rim


func sync(gore: GoreSim) -> void:
	multimesh.visible_instance_count = gore.droplet_count
	for i: int in gore.droplet_count:
		var shape: Transform2D = GoreQuad.droplet(
			gore.drop_positions[i],
			gore.drop_velocities[i],
			gore.drop_sizes[i],
		)
		multimesh.set_instance_transform_2d(i, shape)
		multimesh.set_instance_color(
			i,
			RaidPalette.MILK_CORE if gore.drop_milk[i] == 1 else RaidPalette.BLOOD_CORE,
		)
