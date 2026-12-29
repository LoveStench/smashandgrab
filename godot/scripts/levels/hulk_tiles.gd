class_name HulkTiles
extends RefCounted
## The raid's front-facing tile atlas (Draft 47) and which tile each cell
## shows. Rendered from Blender models (tools/blender/world.py), an atlas a
## biome (atlas_path):
##   row 0: floors   plate, inset plate, grate, bolts, marked, hatch
##   row 1: faces    plain and five with something on them
##   row 2: wall tops, column = n*4 + w*2 + e (trim on each side open to floor)
## A wall cell with open floor below shows a face; any other wall cell shows a
## top. Floors and faces mix their variants by a hash of the cell and the
## level seed, so one seed always looks the same.

const TILE := 32
const ATLAS_SIZE := Vector2i(8, 3)
const FLOOR_ROW := 0
const FACE_ROW := 1
const TOP_ROW := 2
const FLOOR_VARIANTS := 6
const FACE_VARIANTS := 6
const ATLAS_PATH := "res://assets/art/tiles/%s/hulk.png"
## Source rectangles in the cropped Tech Lab 1 sheet (art bible art_tiles_lab1_src).
const SRC_FACES: Array[Vector2i] = [
	Vector2i(32, 0),
	Vector2i(64, 0),
	Vector2i(0, 0),
	Vector2i(96, 0),
]
const SRC_PLATE_HALF := Rect2i(0, 80, 16, 32)
const SRC_INSET := Rect2i(32, 64, 32, 32)
const SRC_GRATE := Rect2i(32, 96, 32, 16)
## Wall-top quarters: left, middle and right columns; top and middle rows.
const SRC_TOP_L := 144
const SRC_TOP_M := 160
const SRC_TOP_R := 192
const SRC_TOP_T := 0
const SRC_TOP_MID := 32


## Where a biome's atlas is.
static func atlas_path(biome: String) -> String:
	return ATLAS_PATH % biome


## The atlas coords of a wall top with trim on the open sides.
static func wall_top(north_open: bool, west_open: bool, east_open: bool) -> Vector2i:
	return Vector2i(int(north_open) * 4 + int(west_open) * 2 + int(east_open), TOP_ROW)


## The atlas coords of a wall face at `cell`.
static func face(cell: Vector2i, level_seed: int, weights: PackedFloat32Array) -> Vector2i:
	return Vector2i(pick(weights, noise(cell, level_seed, 1)), FACE_ROW)


## The atlas coords of a floor at `cell`.
static func floor_tile(cell: Vector2i, level_seed: int, weights: PackedFloat32Array) -> Vector2i:
	return Vector2i(pick(weights, noise(cell, level_seed, 2)), FLOOR_ROW)


## The atlas coords for a wall cell, given which neighbours are walls.
static func wall_tile(
	cell: Vector2i,
	level_seed: int,
	weights: PackedFloat32Array,
	is_wall: Callable,
) -> Vector2i:
	if not is_wall.call(cell + Vector2i.DOWN):
		return face(cell, level_seed, weights)
	return wall_top(
		not is_wall.call(cell + Vector2i.UP),
		not is_wall.call(cell + Vector2i.LEFT),
		not is_wall.call(cell + Vector2i.RIGHT),
	)


## Index into weights for r in [0, 1); 0 if the weights are empty or zero.
static func pick(weights: PackedFloat32Array, r: float) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += maxf(w, 0.0)
	if total <= 0.0:
		return 0
	var target: float = r * total
	for k: int in weights.size():
		target -= maxf(weights[k], 0.0)
		if target < 0.0:
			return k
	return weights.size() - 1


## A stable value in [0, 1) for a cell, seed and salt (same on every platform).
static func noise(cell: Vector2i, level_seed: int, salt: int) -> float:
	var h: int = (cell.x * 73856093) ^ (cell.y * 19349663) ^ (level_seed * 83492791) ^ (
		salt * 2654435761
	)
	h &= 0xffffffff
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	h ^= h >> 16
	return float(h) / 4294967296.0


## The atlas before Draft 81, from a recoloured Tech Lab 1 sheet (three floors,
## four faces). Not drawn in the game any more.
static func build_atlas(sheet: Image) -> Image:
	var src: Image = sheet.duplicate()
	src.convert(Image.FORMAT_RGBA8)
	var atlas := Image.create(ATLAS_SIZE.x * TILE, ATLAS_SIZE.y * TILE, false, Image.FORMAT_RGBA8)
	_blit_floors(src, atlas)
	for k: int in SRC_FACES.size():
		atlas.blit_rect(
			src,
			Rect2i(SRC_FACES[k], Vector2i(TILE, TILE)),
			Vector2i(k, FACE_ROW) * TILE,
		)
	for k: int in 8:
		_blit_top(src, atlas, k & 4 != 0, k & 2 != 0, k & 1 != 0, Vector2i(k, TOP_ROW) * TILE)
	return atlas


static func _blit_floors(src: Image, atlas: Image) -> void:
	var half: Image = src.get_region(SRC_PLATE_HALF)
	atlas.blit_rect(half, Rect2i(Vector2i.ZERO, half.get_size()), Vector2i.ZERO)
	half.flip_x()
	atlas.blit_rect(half, Rect2i(Vector2i.ZERO, half.get_size()), Vector2i(16, 0))
	atlas.blit_rect(src, SRC_INSET, Vector2i(TILE, 0))
	atlas.blit_rect(src, SRC_GRATE, Vector2i(2 * TILE, 0))
	atlas.blit_rect(src, SRC_GRATE, Vector2i(2 * TILE, 16))


static func _blit_top(
	src: Image,
	atlas: Image,
	north: bool,
	west: bool,
	east: bool,
	at: Vector2i,
) -> void:
	var top_y: int = SRC_TOP_T if north else SRC_TOP_MID
	var left_x: int = SRC_TOP_L if west else SRC_TOP_M
	var right_x: int = SRC_TOP_R if east else SRC_TOP_M + 16
	atlas.blit_rect(src, Rect2i(left_x, top_y, 16, 16), at)
	atlas.blit_rect(src, Rect2i(right_x, top_y, 16, 16), at + Vector2i(16, 0))
	atlas.blit_rect(src, Rect2i(left_x, SRC_TOP_MID + 16, 16, 16), at + Vector2i(0, 16))
	atlas.blit_rect(src, Rect2i(right_x, SRC_TOP_MID + 16, 16, 16), at + Vector2i(16, 16))
