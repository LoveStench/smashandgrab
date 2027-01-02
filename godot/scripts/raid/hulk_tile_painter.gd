class_name HulkTilePainter
extends RefCounted
## Paints a raid level with the biomes' front-facing tiles (Draft 47). One
## TileSet holds an atlas source per biome in the hulk (source id = biome
## index); each tile also has an alternative per neighbouring biome and fade
## step whose material mixes in that biome's atlas (tile_blend.gdshader), so
## a border fades over about a room. What grows in a biome (flesh, moss) is painted on
## a second layer, thinning out across a blend. Gaps are not painted here.

## A source for each growing biome (HulkTilesDef.growing), from this one up.
const GROWTH_SOURCE := 100
const GROWTH_PATH := "res://assets/art/tiles/%s/growth.png"
## Growth on the floor comes in patches this many tiles square, side by side
## on the sheet; the faces are the row below them.
const GROWTH_PATCH := 3
const GROWTH_PATCHES := 4
const GROWTH_FACE_ROW := GROWTH_PATCH
const GROWTH_FACE_TILES := 4
const BLEND_SHADER := preload("res://resources/shaders/tile_blend.gdshader")

var def: HulkTilesDef
var biomes := PackedStringArray()
var blend: BiomeBlend
var level_seed: int = 0
var _grid: RoomGrid
var _tiles: TileSet
var _atlases: Array[Texture2D] = []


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
	for i: int in biomes.size():
		add_biome(i)
	var growing: PackedStringArray = def.growing()
	for k: int in growing.size():
		var wanted: bool = k == 0 or biomes.has(growing[k])
		if wanted and not _tiles.has_source(GROWTH_SOURCE + k):
			_tiles.add_source(_growth_source(growing[k]), GROWTH_SOURCE + k)
	return _tiles


## Biome `i`'s part of tile_set(), ahead of it: all of them at once is too much
## for one frame of the launch. Does nothing for one there is not, or twice.
func add_biome(i: int) -> void:
	if _tiles == null:
		_tiles = TileSet.new()
		_tiles.tile_size = Vector2i(HulkTiles.TILE, HulkTiles.TILE)
		for id: String in biomes:
			_atlases.append(load(HulkTiles.atlas_path(id)))
	if i < biomes.size() and not _tiles.has_source(i):
		_tiles.add_source(_atlas_source(i, _atlases), i)


## Paints every non-gap cell of `grid` on `layer`, and what grows on `growth`.
func paint(layer: TileMapLayer, growth: TileMapLayer, grid: RoomGrid) -> void:
	_grid = grid
	var growing: PackedStringArray = def.growing()
	for y: int in grid.height:
		for x: int in grid.width:
			var cell := Vector2i(x, y)
			if grid.is_gap(cell):
				continue
			var coords: Vector2i = _coords(cell)
			var alt: int = alternative(blend.other_at(cell), blend.step_at(cell))
			layer.set_cell(cell, blend.biome_at(cell), coords, alt)
			for k: int in growing.size():
				var index: int = biomes.find(growing[k])
				if index >= 0:
					_paint_growth(growth, cell, coords, index, GROWTH_SOURCE + k)


func is_wall(cell: Vector2i) -> bool:
	return _grid.is_solid(cell) or _grid.is_vent(cell)


func _coords(cell: Vector2i) -> Vector2i:
	if is_wall(cell):
		return HulkTiles.wall_tile(cell, level_seed, def.face_weights, is_wall)
	return HulkTiles.floor_tile(cell, level_seed, def.floor_weights)


func _paint_growth(
	growth: TileMapLayer,
	cell: Vector2i,
	coords: Vector2i,
	index: int,
	source: int,
) -> void:
	var share: float = blend.share_of(cell, index)
	if share <= 0.0:
		return
	var r: float = HulkTiles.noise(cell, level_seed, 4)
	if coords.y == HulkTiles.FLOOR_ROW:
		var patch: int = growth_patch(
			cell,
			def.growth_floor * blend.share_of(_patch_middle(cell), index),
		)
		if patch >= 0:
			var part := Vector2i(cell.x % GROWTH_PATCH, cell.y % GROWTH_PATCH)
			growth.set_cell(cell, source, Vector2i(patch * GROWTH_PATCH, 0) + part)
	elif coords.y == HulkTiles.FACE_ROW and r < def.growth_face * share:
		var pick: int = int(HulkTiles.noise(cell, level_seed, 5) * GROWTH_FACE_TILES)
		growth.set_cell(cell, source, Vector2i(pick, GROWTH_FACE_ROW))


## A patch is there or not as a whole, so its middle decides.
func _patch_middle(cell: Vector2i) -> Vector2i:
	var middle: Vector2i = cell / GROWTH_PATCH * GROWTH_PATCH + Vector2i.ONE
	return middle if _grid.in_bounds(middle) else cell


## The patch of growth lying over `cell`, or -1 for none: every cell of a
## three by three block shows its own part of one patch.
func growth_patch(cell: Vector2i, chance: float) -> int:
	var block: Vector2i = cell / GROWTH_PATCH
	if HulkTiles.noise(block, level_seed, 4) >= chance:
		return -1
	return int(HulkTiles.noise(block, level_seed, 5) * GROWTH_PATCHES)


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


func _growth_source(biome: String) -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = load(GROWTH_PATH % biome)
	source.texture_region_size = Vector2i(HulkTiles.TILE, HulkTiles.TILE)
	for y: int in GROWTH_PATCH:
		for x: int in GROWTH_PATCH * GROWTH_PATCHES:
			source.create_tile(Vector2i(x, y))
	for x: int in GROWTH_FACE_TILES:
		source.create_tile(Vector2i(x, GROWTH_FACE_ROW))
	return source
