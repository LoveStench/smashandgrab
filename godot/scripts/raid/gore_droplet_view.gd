extends MultiMeshInstance2D
## Draws GoreSim's flying droplets in one MultiMesh, above the swarm: round
## blobs stretched along their flight (art bible fx_gore_droplet).

const DROPLET := Color("9a2448")
const DISC_SIZE := 16


func setup(capacity: int) -> void:
	multimesh = GoreQuad.multimesh(capacity)
	texture = GoreQuad.disc_texture(DISC_SIZE)


func sync(gore: GoreSim) -> void:
	multimesh.visible_instance_count = gore.droplet_count
	for i: int in gore.droplet_count:
		var shape: Transform2D = GoreQuad.droplet(
			gore.drop_positions[i],
			gore.drop_velocities[i],
			gore.drop_sizes[i],
		)
		multimesh.set_instance_transform_2d(i, shape)
		multimesh.set_instance_color(i, DROPLET)
