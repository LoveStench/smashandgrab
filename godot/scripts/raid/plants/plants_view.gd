class_name PlantsView
extends Node2D
## The Biodome's tall plants (Draft 110, art bible art_plants), over the
## creatures: what sleeps in them is hidden, and they part round you and round
## whatever is awake (FoliageMask, foliage.gdshader). The stubble left where they
## were cut is a second one of these, under the creatures (`low`).

const SHEET := preload("res://assets/art/raid/plants.png")
const SHADER := preload("res://resources/shaders/foliage.gdshader")
const CELL := Vector2(48, 64)
## From the middle of a cell down to the middle of its tile.
const DROP := 18.0
## The cells of the sheet with stubble, after the tall ones.
const STUBS := 2
## Floats an instance has: its transform, then its custom data.
const STRIDE := 12
const CUSTOM := 8

var plants: RaidPlants
var swarm: SwarmSim
var player: RaidPlayer
var low: bool = false

var _mesh: MultiMesh
var _view: MultiMeshInstance2D
var _mask: FoliageMask
var _material: ShaderMaterial
var _buffer := PackedFloat32Array()
var _index: Dictionary[Vector2i, int] = { }
var _shaken: Dictionary[Vector2i, bool] = { }
var _clock: float = 0.0


func setup(tall: RaidPlants, who: RaidPlayer, all: SwarmSim, under: bool) -> void:
	plants = tall
	player = who
	swarm = all
	low = under
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_2D
	_mesh.use_custom_data = true
	_mesh.mesh = SpriteBatch.make_rect(CELL)
	_view = MultiMeshInstance2D.new()
	_view.multimesh = _mesh
	_view.texture = SHEET
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_view.material = _material
	add_child(_view)
	if not low:
		_mask = FoliageMask.new(swarm.capacity + 1)
		add_child(_mask)
		_material.set_shader_parameter("parted", _mask.get_texture())
		_material.set_shader_parameter("mask_area", FoliageMask.AREA)
		_material.set_shader_parameter("push", plants.def.part_push)
	rebuild()


## Lays every tile again, the furthest first.
func rebuild() -> void:
	var cells: Array[Vector2i] = plants.stubs() if low else plants.cells()
	_index.clear()
	_shaken.clear()
	_buffer.resize(cells.size() * STRIDE)
	_buffer.fill(0.0)
	for k: int in cells.size():
		var at: Vector2 = RoomGrid.cell_center(cells[k]) - Vector2(0, DROP)
		var from: int = k * STRIDE
		_index[cells[k]] = k
		_buffer[from] = 1.0
		_buffer[from + 3] = at.x
		_buffer[from + 5] = 1.0
		_buffer[from + 7] = at.y
		_buffer[from + CUSTOM] = _column(cells[k])
		_buffer[from + CUSTOM + 1] = HulkTiles.noise(cells[k], 0, 11)
	_mesh.instance_count = cells.size()
	_upload()


func _column(cell: Vector2i) -> float:
	var kind: int = RaidPlants.kind_of(cell)
	return float(RaidPlants.KINDS + kind % STUBS if low else kind)


func _upload() -> void:
	if not _buffer.is_empty():
		_mesh.buffer = _buffer


## `news`: what was cut and whether any grew since the last frame.
func sync(delta: float, cut: Array[Vector2i], grew: bool) -> void:
	_clock += delta
	if grew or (low and not cut.is_empty()):
		rebuild()
	elif not low:
		_change(cut)
	if low:
		return
	_material.set_shader_parameter("clock", _clock)
	if plants.count() == 0:
		_mask.rest()
		return
	var middle: Vector2 = player.camera.get_screen_center_position()
	var body: float = player.state.def.radius
	_mask.sync(swarm, player.position, body, middle, plants.def.part_margin)
	_material.set_shader_parameter("mask_corner", _mask.corner)


## Hides what was cut and shakes what shakes, without laying the rest again.
func _change(cut: Array[Vector2i]) -> void:
	var changed: bool = false
	for cell: Vector2i in cut:
		if _index.has(cell):
			_buffer[_index[cell] * STRIDE + CUSTOM] = -1.0
			changed = true
	for cell: Vector2i in _shaken.keys():
		if not plants.shaking.has(cell):
			_shake(cell, 0.0)
			_shaken.erase(cell)
			changed = true
	for cell: Vector2i in plants.shaking:
		if _index.has(cell):
			_shake(cell, plants.shaking[cell] / plants.def.shake_seconds)
			_shaken[cell] = true
			changed = true
	if changed:
		_upload()


func _shake(cell: Vector2i, amount: float) -> void:
	_buffer[_index[cell] * STRIDE + CUSTOM + 2] = amount
