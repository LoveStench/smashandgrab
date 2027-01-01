class_name SwarmTypeViews
extends Node2D
## Draws a mixed swarm: one MultiMesh per creature type (one atlas each, so
## one draw per type), filled in a single pass over SwarmSim's arrays. Each
## atlas holds the creature's looks-only variants left to right and its
## movement loop top to bottom; the creature_atlas shader plays it from the
## instance's custom data, so animation costs no per-enemy work here.
## Flyers draw above walkers and cast a soft shadow on the floor below them.
## Anchored creatures (nests, Draft 29) throb when hit (HitThrob) and show a
## health bar once damaged, drawn above everything else here.

const FLASH_COLOUR := Color(2.2, 2.2, 2.2)
## Elites (Draft 41) are drawn bigger and lit up.
const ELITE_TINT := Color(1.7, 1.5, 1.35)
const SHADOW_COLOUR := Color(0, 0, 0, 0.35)
const SHADOW_OFFSET := Vector2(0, 12)
const BAR_SIZE := Vector2(32, 4)
const BAR_BACK := Color(0, 0, 0, 0.7)
const BAR_FILL := Color("e6dcc0")

## In _lit: this instance has not been drawn.
const NOT_YET := 2

var throb := HitThrob.new()

var _views: Array[MultiMeshInstance2D] = []
var _shadows: Array[MultiMeshInstance2D] = [] ## null for walkers.
var _meshes: Array[MultiMesh] = []
var _shadow_meshes: Array[MultiMesh] = [] ## null for walkers.
var _counts := PackedInt32Array()
var _anchored := PackedByteArray()
var _bars: Node2D
var _bar_at := PackedVector2Array()
var _bar_fill := PackedFloat32Array()
var _clock: float = 0.0
## A sleeping nest is still; everything else breathes.
var _asleep_speed := PackedFloat32Array()
var _capacity: int = 0
## What each instance (type * capacity + its place) was last given: whose look, and
## whether lit. Most stay the same, and setting them costs more than looking.
var _look_of := PackedInt64Array()
var _lit := PackedByteArray()


## `textures[t]` is creature type t's sprite (facing +x); quads match its size.
func setup(swarm: SwarmSim, textures: Array[Texture2D], capacity: int) -> void:
	var shadow_layer := Node2D.new()
	var ground_layer := Node2D.new()
	var air_layer := Node2D.new()
	for layer: Node2D in [shadow_layer, ground_layer, air_layer]:
		add_child(layer)
	for t: int in swarm.type_count():
		var def: EnemyDef = swarm.def_of_type(t)
		var flies: bool = def.flies()
		var view: MultiMeshInstance2D = _batch(textures[t], capacity, def)
		if def.elite:
			view.modulate = ELITE_TINT
		(air_layer if flies else ground_layer).add_child(view)
		_views.append(view)
		_meshes.append(view.multimesh)
		var shadow: MultiMeshInstance2D = null
		if flies:
			shadow = _batch(textures[t], capacity, def)
			shadow.modulate = SHADOW_COLOUR
			shadow_layer.add_child(shadow)
		_shadows.append(shadow)
		_shadow_meshes.append(shadow.multimesh if shadow != null else null)
	_counts.resize(swarm.type_count())
	_anchored.resize(swarm.type_count())
	for t: int in swarm.type_count():
		_anchored[t] = 1 if swarm.def_of_type(t).move_speed <= 0.0 else 0
		_asleep_speed.append(0.0 if _anchored[t] == 1 else SpriteBatch.ASLEEP_SPEED)
	_capacity = capacity
	_look_of.resize(swarm.type_count() * capacity)
	_look_of.fill(-1)
	_lit.resize(swarm.type_count() * capacity)
	_lit.fill(NOT_YET)
	_bars = Node2D.new()
	_bars.name = "Bars"
	add_child(_bars)
	_bars.draw.connect(_draw_bars)


func _process(delta: float) -> void:
	throb.tick(delta)
	_clock += delta
	for t: int in _views.size():
		(_views[t].material as ShaderMaterial).set_shader_parameter("clock", _clock)
		if _shadows[t] != null:
			(_shadows[t].material as ShaderMaterial).set_shader_parameter("clock", _clock)


## Leaves creature type t to a view of its own (the Scorpion).
func hide_type(type: int) -> void:
	_views[type].visible = false


## The whole atlas for creature type t.
func texture_of(type: int) -> Texture2D:
	return _views[type].texture


func sync(swarm: SwarmSim) -> void:
	_counts.fill(0)
	_bar_at.clear()
	_bar_fill.clear()
	var gait: SwarmGait = swarm.gait
	# Held for the loop: reading a member through `swarm` each time costs more.
	var types: PackedByteArray = swarm.types
	var awake: PackedByteArray = swarm.awake
	var flash: PackedFloat32Array = swarm.flash
	var facings: PackedFloat32Array = swarm.facings
	var positions: PackedVector2Array = swarm.positions
	var ids: PackedInt32Array = swarm.ids
	for i: int in swarm.count:
		var t: int = types[i]
		var k: int = _counts[t]
		_counts[t] = k + 1
		var xf: Transform2D
		if gait == null:
			xf = Transform2D(facings[i], positions[i])
		else:
			xf = gait.shape_of(i, facings[i], positions[i], awake[i] == 1)
		if _anchored[t] == 1:
			xf = _anchored_transform(swarm, i, xf)
		var mesh: MultiMesh = _meshes[t]
		var shadow: MultiMesh = _shadow_meshes[t]
		mesh.set_instance_transform_2d(k, xf)
		if shadow != null:
			shadow.set_instance_transform_2d(k, xf.translated(SHADOW_OFFSET))
		var slot: int = t * _capacity + k
		var lit: int = 1 if flash[i] > 0.0 else 0
		if _lit[slot] != lit:
			_lit[slot] = lit
			mesh.set_instance_color(k, FLASH_COLOUR if lit == 1 else Color.WHITE)
		var look: int = ids[i] * 2 + awake[i]
		if _look_of[slot] != look:
			_look_of[slot] = look
			_give_look(swarm, i, mesh, shadow, k)
	_bars.queue_redraw()
	for t: int in _views.size():
		_views[t].multimesh.visible_instance_count = _counts[t]
		if _shadows[t] != null:
			_shadows[t].multimesh.visible_instance_count = _counts[t]


## Tells the shader which look instance `k` has and how fast it moves.
func _give_look(swarm: SwarmSim, i: int, mesh: MultiMesh, shadow: MultiMesh, k: int) -> void:
	var frame: Color = SpriteBatch.creature_custom(
		swarm.variants[i],
		swarm.ids[i],
		1.0 if swarm.awake[i] == 1 else _asleep_speed[swarm.types[i]],
	)
	mesh.set_instance_custom_data(k, frame)
	if shadow != null:
		shadow.set_instance_custom_data(k, frame)


## Throb and (once damaged) a health bar for anchored enemy i.
func _anchored_transform(swarm: SwarmSim, i: int, xf: Transform2D) -> Transform2D:
	var def: EnemyDef = swarm.def_of(i)
	var full: float = swarm.full_health(i)
	throb.note(swarm.ids[i], swarm.health[i], full)
	if swarm.health[i] < full:
		_bar_at.append(swarm.positions[i] - Vector2(BAR_SIZE.x * 0.5, def.radius + 12.0))
		_bar_fill.append(clampf(swarm.health[i] / full, 0.0, 1.0))
	var s: float = throb.scale_of(swarm.ids[i])
	return Transform2D(xf.get_rotation(), Vector2(s, s), 0.0, xf.origin)


func _draw_bars() -> void:
	for k: int in _bar_at.size():
		var at: Vector2 = _bar_at[k]
		_bars.draw_rect(Rect2(at, BAR_SIZE), BAR_BACK)
		_bars.draw_rect(
			Rect2(at + Vector2.ONE, Vector2((BAR_SIZE.x - 2) * _bar_fill[k], 2)),
			BAR_FILL,
		)


## Anchored health bars drawn last sync (tests).
func bars_drawn() -> int:
	return _bar_at.size()


## Instances drawn last sync for creature type t (tests).
func drawn(type: int) -> int:
	return _counts[type]


static func _batch(texture: Texture2D, capacity: int, def: EnemyDef) -> MultiMeshInstance2D:
	var view := MultiMeshInstance2D.new()
	view.texture = texture
	view.material = SpriteBatch.creature_material(texture, def.loop_fps)
	var side: float = SpriteBatch.creature_frame(texture) * def.draw_scale
	view.multimesh = SpriteBatch.batch(side, capacity, true)
	return view
