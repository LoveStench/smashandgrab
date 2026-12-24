class_name FloorPlan
extends RefCounted
## Every floor tile of a raid level, worked out before the raid is shown:
## picking and fading the tiles of a big hulk takes a few hundred
## milliseconds, so LevelPrebuild does it on its worker thread while the
## launch plays, and the raid only hands the result to its layers. Holds the
## layers' tile data (TileMapLayer.tile_map_data) and each cell's biome.

## Tiles for the test level and any biome without its own (Draft 47).
const DEFAULT_BIOME := "industrial"
const GAP_TILE := Vector2i(3, 0)

## The biomes the tiles come from, in tile source order.
var ids := PackedStringArray()
var blend: BiomeBlend
var painter: HulkTilePainter
var gaps := PackedByteArray()
var tiles := PackedByteArray()
var growth := PackedByteArray()


## `level` is null on the test level (one biome).
static func build(
	grid: RoomGrid,
	level: GeneratedLevel,
	tiles_def: HulkTilesDef,
	seed_value: int,
) -> FloorPlan:
	var plan := FloorPlan.new()
	plan.ids = _biomes_with_tiles(level)
	plan.blend = BiomeBlend.build(
		Vector2i(grid.width, grid.height),
		_biome_indices(grid, level, plan.ids),
		tiles_def.blend_radius,
		tiles_def.blend_jitter,
		seed_value,
	)
	plan.painter = HulkTilePainter.new(tiles_def, plan.ids, plan.blend, seed_value)
	plan._paint(grid)
	return plan


## The biome id a cell's tiles come from.
func biome_id_at(cell: Vector2i) -> String:
	return ids[maxi(blend.biome_at(cell), 0)]


## Paints on layers outside the scene tree, which a worker thread may do.
func _paint(grid: RoomGrid) -> void:
	var gap_layer := TileMapLayer.new()
	var tile_layer := TileMapLayer.new()
	var growth_layer := TileMapLayer.new()
	for y: int in grid.height:
		for x: int in grid.width:
			if grid.is_gap(Vector2i(x, y)):
				gap_layer.set_cell(Vector2i(x, y), 0, GAP_TILE)
	painter.paint(tile_layer, growth_layer, grid)
	gaps = gap_layer.tile_map_data
	tiles = tile_layer.tile_map_data
	growth = growth_layer.tile_map_data
	for layer: TileMapLayer in [gap_layer, tile_layer, growth_layer]:
		layer.free()


## The hulk's biomes that have tiles (the test level is Industrial).
static func _biomes_with_tiles(level: GeneratedLevel) -> PackedStringArray:
	var found := PackedStringArray()
	if level != null:
		for id: String in level.hulk.biomes:
			if ResourceLoader.exists(TileRecolour.output_path(id, "tech_lab_1")):
				found.append(id)
	if found.is_empty():
		found.append(DEFAULT_BIOME)
	return found


## Each cell's biome as an index into `biomes` (-1 outside the rooms).
static func _biome_indices(
	grid: RoomGrid,
	level: GeneratedLevel,
	biomes: PackedStringArray,
) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(grid.width * grid.height)
	out.fill(-1 if level != null else 0)
	if level == null:
		return out
	for y: int in grid.height:
		for x: int in grid.width:
			out[y * grid.width + x] = biomes.find(level.biome_at(Vector2i(x, y)))
	return out
