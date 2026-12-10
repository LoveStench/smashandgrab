class_name BitGrainView
extends Node2D
## Draws BitGrains in one batch: a grain_size square quad per pixel (1x1 or
## 2x2, live-tunable), snapped to whole game pixels, doubled for a nugget
## (a pixel worth more than 1, folded at the cap).
## Hue and twinkle phase go in instance custom data and the shader colours
## them, so only pixels BitGrains marked dirty are rewritten (a moved pixel
## only its place, a reslotted one its colour too), found with the native
## PackedByteArray.find, and resting pixels cost nothing per frame. Drawn under the item loot, above gore and
## below enemy fire (DESIGN §4). See art bible (fx_bit_grains).

const SHADER := preload("res://resources/shaders/bit_grain.gdshader")
const NUGGET_SCALE := 2.0

var _pixels: MultiMeshInstance2D
var _hues: float = 12.0
var _rules: LootRulesDef
var _size: int = 1
var _cycle: float = 0.0


func setup(capacity: int, rules: LootRulesDef) -> void:
	_hues = float(maxi(rules.grain_hues, 1))
	_rules = rules
	_size = rules.grain_size
	_pixels = MultiMeshInstance2D.new()
	_pixels.multimesh = SpriteBatch.batch(1.0, capacity, true)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("saturation", rules.grain_saturation)
	material.set_shader_parameter("cycle_seconds", rules.grain_cycle_seconds)
	material.set_shader_parameter("twinkle_period", rules.grain_twinkle_period)
	material.set_shader_parameter("twinkle_seconds", rules.grain_twinkle_seconds)
	_pixels.material = material
	_cycle = rules.grain_cycle_seconds
	for i: int in capacity:
		_pixels.multimesh.set_instance_color(i, Color.WHITE)
	add_child(_pixels)


func sync(grains: BitGrains) -> void:
	var mm: MultiMesh = _pixels.multimesh
	if _rules.grain_cycle_seconds != _cycle:
		_cycle = _rules.grain_cycle_seconds
		(_pixels.material as ShaderMaterial).set_shader_parameter("cycle_seconds", _cycle)
	if _rules.grain_size != _size:
		_size = _rules.grain_size
		for i: int in grains.count:
			if grains.dirty[i] == BitGrains.CLEAN:
				grains.dirty[i] = BitGrains.MOVED
	_redraw(mm, grains, BitGrains.MOVED, false)
	_redraw(mm, grains, BitGrains.RESLOTTED, true)
	mm.visible_instance_count = grains.count


## Redraws every live pixel whose dirty flag is `flag`, then clears it.
func _redraw(mm: MultiMesh, grains: BitGrains, flag: int, colour: bool) -> void:
	var i: int = grains.dirty.find(flag)
	while i >= 0 and i < grains.count:
		mm.set_instance_transform_2d(
			i,
			pixel_transform(grains.positions[i], grains.values[i], _size),
		)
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


## Where a pixel at `position` worth `value` is drawn, `size` game pixels
## square (doubled for a nugget). An odd size is centred on a pixel's middle,
## an even one on its corner, so either covers whole game pixels.
static func pixel_transform(position: Vector2, value: int, size: int = 1) -> Transform2D:
	var cell: Vector2 = position.floor()
	var side: float = maxi(size, 1) * (NUGGET_SCALE if value > 1 else 1.0)
	var at: Vector2 = cell if int(side) % 2 == 0 else cell + Vector2(0.5, 0.5)
	return Transform2D(Vector2(side, 0), Vector2(0, side), at)


func pixels_drawn() -> int:
	return _pixels.multimesh.visible_instance_count
