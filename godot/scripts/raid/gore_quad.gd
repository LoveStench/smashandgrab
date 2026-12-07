class_name GoreQuad
extends RefCounted
## Shared helpers for drawing gore droplets: a MultiMesh of centred unit quads
## carrying a round blob texture, each instance stretched along its velocity
## so a flying droplet reads as a drop, never a square.

## Speed at which a droplet is drawn twice as long as it is wide.
const STRETCH_SPEED := 250.0
const MAX_STRETCH := 2.5


static func multimesh(capacity: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.mesh = _unit_quad()
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	return mm


## Transform for a droplet of `size` pixels at a whole-pixel position,
## stretched along its velocity.
static func droplet(position: Vector2, velocity: Vector2, size: float) -> Transform2D:
	var width: float = maxf(roundf(size), 1.0)
	var stretch: float = minf(1.0 + velocity.length() / STRETCH_SPEED, MAX_STRETCH)
	return Transform2D(velocity.angle(), Vector2(width * stretch, width), 0.0, position.round())


## A white disc with a hard edge, for MultiMeshInstance2D.texture.
static func disc_texture(diameter: int) -> ImageTexture:
	var image := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var centre := Vector2(diameter, diameter) * 0.5
	var radius_sq: float = (diameter * 0.5) ** 2
	for y: int in diameter:
		for x: int in diameter:
			var inside: bool = (Vector2(x, y) + Vector2(0.5, 0.5)).distance_squared_to(centre) <= radius_sq
			image.set_pixel(x, y, Color.WHITE if inside else Color(1, 1, 1, 0))
	return ImageTexture.create_from_image(image)


static func _unit_quad() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array(
		[Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	)
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
