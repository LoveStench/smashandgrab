class_name HulkTilePainter
extends RefCounted
## Paints a raid level with the biomes' front-facing tiles (Draft 47). One
## TileSet holds an atlas source per biome in the hulk (source id = biome
## index); each tile also has an alternative per neighbouring biome and fade
## step whose material mixes in that biome's atlas (tile_blend.gdshader), so
## a border fades over about a room. The growth biome's flesh is painted on
## a second layer, thinning out across a blend. Gaps are not painted here.

const GROWTH_SOURCE := 100
const GROWTH_PATH := "res://assets/art/tiles/flesh/growth.png"
const GROWTH_FLOOR_TILES := 8
const GROWTH_FACE_TILES := 4
const BLEND_SHADER := preload("res://resources/shaders/tile_blend.gdshader")

var def: HulkTilesDef
var biomes := PackedStringArray()
var blend: BiomeBlend
var level_seed: int = 0
var _grid: RoomGrid


func _init(
	tiles_def: HulkTilesDef,
	biome_ids: PackedStringArray,
	cell_blend: BiomeBlend,
	seed_value: int,
) -> void:
	def = tiles_def
	biomes = biome_ids
	blend = cell_blend
	level_seed = seed_value


## The alternative tile id for fading towards biome `other` by `step`.
static func alternative(other: int, step: int) -> int:
	return 0 if other < 0 or step <= 0 else other * BiomeBlend.MAX_STEP + step


## True for the atlas coords that hold a tile (HulkTiles layout).
static func is_tile(coords: Vector2i) -> bool:
	match coords.y:
		HulkTiles.FLOOR_ROW:
			return coords.x < HulkTiles.FLOOR_VARIANTS
		HulkTiles.FACE_ROW:
			return coords.x < HulkTiles.FACE_VARIANTS
		HulkTiles.TOP_ROW:
			return coords.x < 8
	return false


func tile_set() -> TileSet:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(HulkTiles.TILE, HulkTiles.TILE)
	var textures: Array[Texture2D] = []
	for id: String in biomes:
		textures.append(load(TileRecolour.output_path(id, "tech_lab_1")))
	for i: int in biomes.size():
		tiles.add_source(_atlas_source(i, textures), i)
	tiles.add_source(_growth_source(), GROWTH_SOURCE)
	return tiles


## Paints every non-gap cell of `grid` on `layer`, and flesh on `growth`.
func paint(layer: TileMapLayer, growth: TileMapLayer, grid: RoomGrid) -> void:
	_grid = grid
	var growth_index: int = biomes.find(def.growth_biome)
	for y: int in grid.height:
		for x: int in grid.width:
			var cell := Vector2i(x, y)
			if grid.is_gap(cell):
				continue
			var coords: Vector2i = _coords(cell)
			var alt: int = alternative(blend.other_at(cell), blend.step_at(cell))
			layer.set_cell(cell, blend.biome_at(cell), coords, alt)
			if growth_index >= 0:
				_paint_growth(growth, cell, coords, blend.share_of(cell, growth_index))


func is_wall(cell: Vector2i) -> bool:
	return _grid.is_solid(cell) or _grid.is_vent(cell)


func _coords(cell: Vector2i) -> Vector2i:
	if is_wall(cell):
		return HulkTiles.wall_tile(cell, level_seed, def.face_weights, is_wall)
	return HulkTiles.floor_tile(cell, level_seed, def.floor_weights)


func _paint_growth(growth: TileMapLayer, cell: Vector2i, coords: Vector2i, share: float) -> void:
	if share <= 0.0:
		return
	var r: float = HulkTiles.noise(cell, level_seed, 4)
	var pick: float = HulkTiles.noise(cell, level_seed, 5)
	if coords.y == HulkTiles.FLOOR_ROW and r < def.growth_floor * share:
		growth.set_cell(cell, GROWTH_SOURCE, Vector2i(int(pick * GROWTH_FLOOR_TILES), 0))
	elif coords.y == HulkTiles.FACE_ROW and r < def.growth_face * share:
		growth.set_cell(cell, GROWTH_SOURCE, Vector2i(int(pick * GROWTH_FACE_TILES), 1))


func _atlas_source(i: int, textures: Array[Texture2D]) -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = textures[i]
	source.texture_region_size = Vector2i(HulkTiles.TILE, HulkTiles.TILE)
	var coords_list: Array[Vector2i] = []
	for y: int in HulkTiles.ATLAS_SIZE.y:
		for x: int in HulkTiles.ATLAS_SIZE.x:
			if is_tile(Vector2i(x, y)):
				source.create_tile(Vector2i(x, y))
				coords_list.append(Vector2i(x, y))
	for j: int in biomes.size():
		if j == i:
			continue
		for step: int in range(1, BiomeBlend.MAX_STEP + 1):
			var material := ShaderMaterial.new()
			material.shader = BLEND_SHADER
			material.set_shader_parameter("other_atlas", textures[j])
			material.set_shader_parameter("amount", float(step) / BiomeBlend.STEPS)
			for coords: Vector2i in coords_list:
				var alt: int = source.create_alternative_tile(coords, alternative(j, step))
				source.get_tile_data(coords, alt).material = material
	return source


func _growth_source() -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = load(GROWTH_PATH)
	source.texture_region_size = Vector2i(HulkTiles.TILE, HulkTiles.TILE)
	for x: int in GROWTH_FLOOR_TILES:
		source.create_tile(Vector2i(x, 0))
	for x: int in GROWTH_FACE_TILES:
		source.create_tile(Vector2i(x, 1))
	return source
