class_name BitGrainView
extends Node2D
## Draws BitGrains in one batch: a 1x1 quad per pixel, snapped to whole game
## pixels, or a 2x2 nugget for a pixel worth more than 1 (folded at the cap).
## Hue and twinkle phase go in instance custom data and the shader colours
## them, so only pixels BitGrains marked dirty are rewritten (a moved pixel
## only its place, a reslotted one its colour too), found with the native
## PackedByteArray.find, and resting pixels cost nothing per frame. Drawn under the item loot, above gore and
## below enemy fire (DESIGN §4). See art bible (fx_bit_grains).

const SHADER := preload("res://resources/shaders/bit_grain.gdshader")
const NUGGET_SCALE := 2.0

var _pixels: MultiMeshInstance2D
var _hues: float = 12.0


func setup(capacity: int, rules: LootRulesDef) -> void:
	_hues = float(maxi(rules.grain_hues, 1))
	_pixels = MultiMeshInstance2D.new()
	_pixels.multimesh = SpriteBatch.batch(1.0, capacity, true)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("saturation", rules.grain_saturation)
	material.set_shader_parameter("twinkle_period", rules.grain_twinkle_period)
	material.set_shader_parameter("twinkle_seconds", rules.grain_twinkle_seconds)
	_pixels.material = material
	for i: int in capacity:
		_pixels.multimesh.set_instance_color(i, Color.WHITE)
	add_child(_pixels)


func sync(grains: BitGrains) -> void:
	var mm: MultiMesh = _pixels.multimesh
	_redraw(mm, grains, BitGrains.MOVED, false)
	_redraw(mm, grains, BitGrains.RESLOTTED, true)
	mm.visible_instance_count = grains.count


## Redraws every live pixel whose dirty flag is `flag`, then clears it.
func _redraw(mm: MultiMesh, grains: BitGrains, flag: int, colour: bool) -> void:
	var i: int = grains.dirty.find(flag)
	while i >= 0 and i < grains.count:
		mm.set_instance_transform_2d(i, pixel_transform(grains.positions[i], grains.values[i]))
		if colour:
			mm.set_instance_custom_data(
				i,
				Color(grains.hues[i] / _hues, grains.phases[i] / 256.0, 0, 0),
			)
		grains.dirty[i] = BitGrains.CLEAN
		i = grains.dirty.find(flag, i + 1)


## Pixels drawn as nuggets (tests and debug; not per frame).
static func nuggets_drawn(grains: BitGrains) -> int:
	var nuggets: int = 0
	for i: int in grains.count:
		if grains.values[i] > 1:
			nuggets += 1
	return nuggets


## Where a pixel at `position` worth `value` is drawn. A 1x1 quad centred on a
## pixel's middle covers exactly that pixel; a 2x2 nugget centred on its
## corner covers four.
static func pixel_transform(position: Vector2, value: int) -> Transform2D:
	var cell: Vector2 = position.floor()
	if value > 1:
		return Transform2D(Vector2(NUGGET_SCALE, 0), Vector2(0, NUGGET_SCALE), cell)
	return Transform2D(Vector2(1, 0), Vector2(0, 1), cell + Vector2(0.5, 0.5))


func pixels_drawn() -> int:
	return _pixels.multimesh.visible_instance_count
