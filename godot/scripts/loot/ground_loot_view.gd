class_name GroundLootView
extends Node2D
## Draws GroundLoot in three batched layers (one draw each): rarity beams
## (rare and up, taller per tier), frames behind item icons whose shape says
## what the item is and whose colour is its rarity (ItemLook; bits have none).
## Supplies sit on a plain white plate instead, dimmed while you are full, and the 16px icons, which bob in
## the shader. Only pieces GroundLoot marked dirty are rewritten, so resting
## loot costs nothing per frame. Colours come from Rarity; prismatic pieces
## are rewritten every frame to cycle their hue. Drawn above gore and below
## enemy fire (DESIGN §4). See art bible (art_loot_*).

const ICON_SHADER := preload("res://resources/shaders/loot_icon.gdshader")
const ICON_SIZE := 16.0
const FRAME_SIZE := 20.0
## A stim or grenade you have no room for.
const REFUSED := Color(1, 1, 1, 0.35)
const BEAM_SIZE := Vector2(6, 64)
## Beam height per tier above rare (rare 1.0, epic 1.35, prismatic 1.7).
const BEAM_STEP := 0.35
const BEAM_ALPHA := 0.75
const BOB_PHASE := 0.37

var _beams: MultiMeshInstance2D
var _frames: MultiMeshInstance2D
var _icons: MultiMeshInstance2D
var _time: float = 0.0


func setup(capacity: int) -> void:
	var icon_atlas: Texture2D = load(LootIcons.ATLAS)
	_beams = _layer(
		load("res://assets/art/loot/loot_beam.png"),
		SpriteBatch.batch_rect(BEAM_SIZE, capacity),
	)
	var frame_atlas: Texture2D = load(ItemLook.ATLAS)
	_frames = _layer(frame_atlas, SpriteBatch.batch(FRAME_SIZE, capacity, true))
	_frames.material = SpriteBatch.variant_material(frame_atlas)
	_icons = _layer(icon_atlas, SpriteBatch.batch(ICON_SIZE, capacity, true))
	var material := ShaderMaterial.new()
	material.shader = ICON_SHADER
	material.set_shader_parameter("frames", float(SpriteBatch.frame_count(icon_atlas)))
	_icons.material = material
	for i: int in capacity:
		_icons.multimesh.set_instance_color(i, Color.WHITE)


func sync(loot: GroundLoot, delta: float) -> void:
	_time += delta
	var dirty: PackedByteArray = loot.dirty
	var tiers: PackedByteArray = loot.tiers
	for i: int in loot.count:
		if dirty[i] == 1 or tiers[i] == Rarity.PRISMATIC:
			_draw_piece(loot, i, tiers[i])
			loot.dirty[i] = 0
	_icons.multimesh.visible_instance_count = loot.count
	_frames.multimesh.visible_instance_count = loot.count
	_beams.multimesh.visible_instance_count = loot.count


## How many beams are showing (tests and debug; not per frame).
func beams_drawn(loot: GroundLoot) -> int:
	var beams: int = 0
	for i: int in loot.count:
		if _has_beam(loot, i):
			beams += 1
	return beams


## Rare and better items, and every blueprint, while they lie on the ground.
static func _has_beam(loot: GroundLoot, i: int) -> bool:
	var blueprint: bool = loot.shapes[i] == ItemLook.Shape.BLUEPRINT
	return loot.pulled[i] == 0 and (blueprint or Rarity.has_beam(loot.tiers[i]))


func _draw_piece(loot: GroundLoot, i: int, tier: int) -> void:
	var at: Vector2 = loot.positions[i].round()
	var bits: bool = loot.item_ids[i] == GroundLoot.BITS
	var bob: float = 0.0 if bits or loot.pulled[i] == 1 else 1.0
	var colour: Color = Rarity.color(tier, _time)
	var xf := Transform2D(0.0, at)
	if loot.shapes[i] == ItemLook.Shape.SUPPLY:
		colour = REFUSED if loot.refused.has(loot.item_ids[i]) else Color.WHITE
	_icons.multimesh.set_instance_color(i, Color(1, 1, 1, colour.a))
	_icons.multimesh.set_instance_transform_2d(i, xf)
	_icons.multimesh.set_instance_custom_data(i, Color(loot.icons[i], bob, i * BOB_PHASE, 0))
	_frames.multimesh.set_instance_transform_2d(i, xf)
	_frames.multimesh.set_instance_custom_data(i, Color(loot.shapes[i], 0, 0, 0))
	_frames.multimesh.set_instance_color(i, Color.TRANSPARENT if bits else colour)
	var beam: bool = _has_beam(loot, i)
	var height: float = 1.0 + maxi(tier - Rarity.BEAM_FROM, 0) * BEAM_STEP
	var lift: Vector2 = Vector2(0, BEAM_SIZE.y * height * 0.5)
	_beams.multimesh.set_instance_transform_2d(
		i,
		Transform2D(Vector2(1, 0), Vector2(0, height), at - lift),
	)
	_beams.multimesh.set_instance_color(i, Color(colour, BEAM_ALPHA) if beam else Color.TRANSPARENT)


func _layer(texture: Texture2D, multimesh: MultiMesh) -> MultiMeshInstance2D:
	var view := MultiMeshInstance2D.new()
	view.texture = texture
	view.multimesh = multimesh
	add_child(view)
	return view
