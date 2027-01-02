class_name FoliageMask
extends SubViewport
## Where the tall plants part (Draft 110): a small picture of the floor on
## screen with a soft light round you and round everything that is awake.
## PlantsView's shader opens the plants where it is bright and leans them away
## where it fades. One draw, however big the swarm.

## World pixels it covers, and how many of its own there are to each.
const AREA := Vector2(1088, 640)
const SCALE := 0.5
## How bright it is where the plants part. Foliage.gdshader has the same number.
const PARTS_AT := 0.45
const BLOB := 64.0

var bodies: MultiMesh
## The world spot of its top left corner.
var corner := Vector2.ZERO


func _init(capacity: int) -> void:
	size = Vector2i(AREA * SCALE)
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	bodies = SpriteBatch.batch(1.0, capacity)
	var view := MultiMeshInstance2D.new()
	view.multimesh = bodies
	view.texture = _blob()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	view.material = add
	add_child(view)


static func _blob() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = int(BLOB)
	texture.height = int(BLOB)
	return texture


## How wide the light round a body is, so the plants part `margin` past it.
static func light_for(body: float, margin: float) -> float:
	return (body + margin) / (1.0 - PARTS_AT)


## Draws it for the plants round `middle`; nothing to draw turns it off.
func sync(swarm: SwarmSim, player: Vector2, body: float, middle: Vector2, margin: float) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	corner = (middle - AREA * 0.5).round()
	canvas_transform = Transform2D(0.0, Vector2.ONE * SCALE, 0.0, -corner * SCALE)
	var seen := Rect2(corner, AREA)
	_put(0, player, light_for(body, margin))
	var n: int = 1
	for i: int in swarm.count:
		if n >= bodies.instance_count:
			break
		if swarm.awake[i] == 1 and seen.has_point(swarm.positions[i]):
			_put(n, swarm.positions[i], light_for(swarm.radius_of(i), margin))
			n += 1
	bodies.visible_instance_count = n


func rest() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _put(n: int, at: Vector2, light: float) -> void:
	bodies.set_instance_transform_2d(n, Transform2D(0.0, Vector2.ONE * light * 2.0, 0.0, at))
	bodies.set_instance_color(n, Color.WHITE)
