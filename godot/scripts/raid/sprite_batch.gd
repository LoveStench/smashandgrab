class_name SpriteBatch
extends RefCounted
## A centred square mesh with 0-1 UVs, for MultiMesh sprite batches.


static func make(size: float) -> ArrayMesh:
	return make_rect(Vector2(size, size))


## A centred `size` rectangle mesh with 0-1 UVs.
static func make_rect(size: Vector2) -> ArrayMesh:
	var h: Vector2 = size * 0.5
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array(
		[Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]
	)
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


const VARIANT_SHADER := preload("res://resources/shaders/variant_atlas.gdshader")


## A MultiMesh of `capacity` 2D instances of a `size` quad, with colours
## (and per-instance custom data for the variant frame if `custom`).
static func batch(size: float, capacity: int, custom: bool = false) -> MultiMesh:
	return batch_rect(Vector2(size, size), capacity, custom)


## As batch(), for a `size` rectangle.
static func batch_rect(size: Vector2, capacity: int, custom: bool = false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = make_rect(size)
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	return mm


## Frames in a creature atlas: square frames laid out left to right.
static func frame_count(atlas: Texture2D) -> int:
	return maxi(atlas.get_width() / atlas.get_height(), 1)


## Material that shows one frame of `atlas` per instance (INSTANCE_CUSTOM.x).
static func variant_material(atlas: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = VARIANT_SHADER
	material.set_shader_parameter("frames", float(frame_count(atlas)))
	return material


## The first (base) frame of a creature atlas, for gibs.
static func base_frame(atlas: Texture2D) -> Texture2D:
	var frame := AtlasTexture.new()
	frame.atlas = atlas
	frame.region = Rect2(0, 0, atlas.get_height(), atlas.get_height())
	return frame
