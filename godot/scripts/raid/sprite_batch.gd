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
const CREATURE_SHADER := preload("res://resources/shaders/creature_atlas.gdshader")
## Looks-only variants in every creature atlas.
const LOOKS := 3
## Golden ratio steps: neighbours by id start far apart in the loop.
const PHASE_STEP := 0.618034
## Sleepers move their loop this fast: they breathe and drift.
const ASLEEP_SPEED := 0.25
## Gibs are cut from this many body radii of the sprite.
const GIB_RADII := 3.0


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


## The side of one square frame of a creature atlas, which holds LOOKS
## looks-only variants left to right and its movement loop top to bottom.
static func creature_frame(atlas: Texture2D) -> int:
	return maxi(atlas.get_width() / LOOKS, 1)


## Frames in a creature atlas's movement loop (1 = it does not move).
static func creature_rows(atlas: Texture2D) -> int:
	return maxi(atlas.get_height() / creature_frame(atlas), 1)


## Material that plays a creature atlas (creature_atlas shader); the view
## moves its `clock` on.
static func creature_material(atlas: Texture2D, fps: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CREATURE_SHADER
	material.set_shader_parameter("variants", float(LOOKS))
	material.set_shader_parameter("rows", float(creature_rows(atlas)))
	material.set_shader_parameter("fps", fps)
	return material


## What the creature shader needs to know about one enemy: its look, where in
## the loop it starts (spread by id so a crowd is out of step) and how fast it plays.
static func creature_custom(variant: int, id: int, speed: float) -> Color:
	return Color(variant, fposmod(id * PHASE_STEP, 1.0), speed, 0.0)


## The middle `side` pixels of a creature atlas's first frame, for gibs: the
## body, without the empty space round it.
static func base_frame(atlas: Texture2D, side: int) -> Texture2D:
	var size: int = creature_frame(atlas)
	var cut: int = clampi(side, 1, size)
	var frame := AtlasTexture.new()
	frame.atlas = atlas
	frame.region = Rect2(Vector2.ONE * ((size - cut) / 2), Vector2.ONE * cut)
	return frame
