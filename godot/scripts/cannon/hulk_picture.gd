class_name HulkPicture
extends RefCounted
## A hulk as the cannon shows it (placeholder, code-drawn; art bible
## ui_cannon_hulk): a long dark hull with plates in its biomes' colours, at
## the hulk's own angle so repeats still vary. Not to scale (DESIGN §2).
## Shapes come from the hulk's seed, so a hulk always looks the same.

const HULL := Color("3a3d46")
const SPINE := Color("1b1d23")
const RIM := Color("5a606e")
const PLATES := 9


## The plates as [centre, size, colour index] in units of the radius.
static func plates(seed_value: int, biome_count: int) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Array] = []
	for k: int in PLATES:
		var centre := Vector2(rng.randf_range(-0.75, 0.75), rng.randf_range(-0.22, 0.22))
		var size := Vector2(rng.randf_range(0.18, 0.45), rng.randf_range(0.1, 0.2))
		out.append([centre, size, k % maxi(biome_count, 1)])
	return out


## Draws `hulk` on `canvas` at `at` with `radius`; `colours` are its biomes' tints.
static func draw(
	canvas: CanvasItem,
	hulk: HulkDef,
	at: Vector2,
	radius: float,
	colours: Array[Color],
	base := Transform2D.IDENTITY,
) -> void:
	canvas.draw_set_transform_matrix(base * Transform2D(hulk.picture_angle, at))
	var hull := PackedVector2Array()
	for k: int in 12:
		var angle: float = k * TAU / 12.0
		hull.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.42))
	canvas.draw_colored_polygon(hull, HULL)
	hull.append(hull[0])
	canvas.draw_polyline(hull, RIM, 2.0)
	for plate: Array in plates(hulk.level_seed, colours.size()):
		var size: Vector2 = plate[1] * radius
		var colour: Color = colours[plate[2]] if not colours.is_empty() else RIM
		canvas.draw_rect(Rect2(plate[0] * radius - size * 0.5, size), colour)
	canvas.draw_rect(Rect2(-radius * 0.9, -2.0, radius * 1.8, 4.0), SPINE)
	canvas.draw_set_transform_matrix(base)
