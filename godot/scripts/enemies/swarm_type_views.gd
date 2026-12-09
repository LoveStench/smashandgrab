class_name SwarmTypeViews
extends Node2D
## Draws a mixed swarm: one MultiMesh per creature type (one atlas each, so
## one draw per type), filled in a single pass over SwarmSim's arrays. Each
## atlas holds the creature's looks-only variants left to right; the
## instance's custom data picks the frame (variant_atlas shader).
## Flyers draw above walkers and cast a soft shadow on the floor below them.

const FLASH_COLOUR := Color(2.2, 2.2, 2.2)
const SHADOW_COLOUR := Color(0, 0, 0, 0.35)
const SHADOW_OFFSET := Vector2(0, 12)

var _views: Array[MultiMeshInstance2D] = []
var _shadows: Array[MultiMeshInstance2D] = [] ## null for walkers.
var _counts := PackedInt32Array()


## `textures[t]` is creature type t's sprite (facing +x); quads match its size.
func setup(swarm: SwarmSim, textures: Array[Texture2D], capacity: int) -> void:
	var shadow_layer := Node2D.new()
	var ground_layer := Node2D.new()
	var air_layer := Node2D.new()
	for layer: Node2D in [shadow_layer, ground_layer, air_layer]:
		add_child(layer)
	for t: int in swarm.type_count():
		var flies: bool = swarm.def_of_type(t).flies()
		var view: MultiMeshInstance2D = _batch(textures[t], capacity)
		(air_layer if flies else ground_layer).add_child(view)
		_views.append(view)
		var shadow: MultiMeshInstance2D = null
		if flies:
			shadow = _batch(textures[t], capacity)
			shadow.modulate = SHADOW_COLOUR
			shadow_layer.add_child(shadow)
		_shadows.append(shadow)
	_counts.resize(swarm.type_count())


## The whole atlas for creature type t.
func texture_of(type: int) -> Texture2D:
	return _views[type].texture


func sync(swarm: SwarmSim) -> void:
	_counts.fill(0)
	for i: int in swarm.count:
		var t: int = swarm.types[i]
		var k: int = _counts[t]
		_counts[t] = k + 1
		var xf := Transform2D(swarm.facings[i], swarm.positions[i])
		_views[t].multimesh.set_instance_transform_2d(k, xf)
		var frame := Color(swarm.variants[i], 0, 0, 0)
		_views[t].multimesh.set_instance_color(
			k,
			FLASH_COLOUR if swarm.flash[i] > 0.0 else Color.WHITE,
		)
		_views[t].multimesh.set_instance_custom_data(k, frame)
		if _shadows[t] != null:
			_shadows[t].multimesh.set_instance_transform_2d(k, xf.translated(SHADOW_OFFSET))
			_shadows[t].multimesh.set_instance_custom_data(k, frame)
	for t: int in _views.size():
		_views[t].multimesh.visible_instance_count = _counts[t]
		if _shadows[t] != null:
			_shadows[t].multimesh.visible_instance_count = _counts[t]


## Instances drawn last sync for creature type t (tests).
func drawn(type: int) -> int:
	return _counts[type]


static func _batch(texture: Texture2D, capacity: int) -> MultiMeshInstance2D:
	var view := MultiMeshInstance2D.new()
	view.texture = texture
	view.material = SpriteBatch.variant_material(texture)
	view.multimesh = SpriteBatch.batch(texture.get_height(), capacity, true)
	return view
