class_name BulkheadArt
extends RefCounted
## Draws the in-house bulkhead sheet (Draft 49, art bible art_bulkheads) in
## the layout BulkheadFrames reads: front-facing doors in the Tech Lab 1
## style, steel with the teal bulkhead marker (RaidPalette.BULKHEAD) so a
## bulkhead reads the same in every biome. tools/gen_bulkhead_art.gd writes
## it; a test fails while the file on disk is out of date. Deterministic.

const PATH := "res://assets/art/doors/bulkheads.png"
const T := BulkheadFrames.TILE
const FRAME := Color("2c3038")
const STEEL := Color("5a606e")
const STEEL_LIGHT := Color("8a92a0")
const SHADOW := Color("3e434e")
const DEEP := Color("121418")
const TORN := Color("1c1e24")
const TEAL := Color("35d6a9")
const TEAL_DARK := Color("1f7d63")
## Shutter height (rows below the housing) for frames 0 to 3.
const SHUTTER_ROWS: Array[int] = [3, 11, 19, 26]
## Blade width for frames 0 to 3.
const BLADE_WIDTH: Array[int] = [0, 4, 7, 10]
const HOUSING := 6
## Shutter slat shading, top to bottom, repeating.
const SLATS: Array[Color] = [STEEL_LIGHT, STEEL, STEEL, SHADOW]
const DENTS: Array[Vector2i] = [Vector2i(9, 14), Vector2i(21, 22), Vector2i(15, 27)]


static func build_sheet() -> Image:
	var image := Image.create(
		BulkheadFrames.FRAMES * T,
		BulkheadFrames.PIECES * T,
		false,
		Image.FORMAT_RGBA8,
	)
	for row: int in BulkheadFrames.PIECES:
		for column: int in BulkheadFrames.FRAMES:
			var at := Vector2i(column, row) * T
			if row < BulkheadFrames.VERTICAL_ROW:
				_horizontal(image, at, row, column)
			else:
				_vertical(image, at, row - BulkheadFrames.VERTICAL_ROW, column)
	return image


## A stable small number for a column or row (torn edges).
static func jag(n: int, spread: int) -> int:
	return (((n * 2654435761) >> 7) & 0xffff) % spread

# --- doors across a horizontal wall: a shutter rolling down ---------------


static func _horizontal(image: Image, at: Vector2i, piece: int, frame: int) -> void:
	_rect(image, at, Rect2i(0, 0, T, HOUSING), FRAME)
	_rect(image, at, Rect2i(0, 1, T, 1), SHADOW)
	_rect(image, at, Rect2i(0, HOUSING - 1, T, 1), STEEL)
	_rect(image, at, Rect2i(13, 2, 6, 2), TEAL)
	if frame == BulkheadFrames.BROKEN:
		_torn_shutter(image, at)
	else:
		_shutter(image, at, SHUTTER_ROWS[mini(frame, BulkheadFrames.SHUT)])
		if frame == BulkheadFrames.BATTERED:
			_dents(image, at)
	_posts(image, at, piece)


static func _shutter(image: Image, at: Vector2i, rows: int) -> void:
	for y: int in range(HOUSING, HOUSING + rows):
		var colour: Color = SLATS[(y - HOUSING) % 4]
		_rect(image, at, Rect2i(0, y, T, 1), colour)
	for y: int in range(HOUSING + rows - 3, HOUSING + rows):
		for x: int in T:
			_dot(image, at, Vector2i(x, y), TEAL if (x + y) % 8 < 4 else FRAME)


static func _torn_shutter(image: Image, at: Vector2i) -> void:
	for x: int in T:
		var length: int = 2 + jag(x / 2, 12)
		for y: int in range(HOUSING, HOUSING + length):
			_dot(image, at, Vector2i(x, y), SLATS[(y - HOUSING) % 4])
		_dot(image, at, Vector2i(x, HOUSING + length), TORN)
	for x: int in [5, 6, 17, 24, 25]:
		_dot(image, at, Vector2i(x, T - 3), SHADOW)
		_dot(image, at, Vector2i(x, T - 2), TORN)


static func _posts(image: Image, at: Vector2i, piece: int) -> void:
	if piece == BulkheadFrames.FIRST or piece == BulkheadFrames.SINGLE:
		_post(image, at, 0)
	if piece == BulkheadFrames.LAST or piece == BulkheadFrames.SINGLE:
		_post(image, at, T - 4)


static func _post(image: Image, at: Vector2i, x: int) -> void:
	_rect(image, at, Rect2i(x, 0, 4, T), FRAME)
	_rect(image, at, Rect2i(x + 1, 0, 2, T), STEEL)
	_rect(image, at, Rect2i(x + 1, 0, 1, T), STEEL_LIGHT)
	_rect(image, at, Rect2i(x + 1, T - 6, 2, 2), TEAL_DARK)

# --- doors in a vertical wall: a blade rising from a floor slot -----------


static func _vertical(image: Image, at: Vector2i, piece: int, frame: int) -> void:
	_slot(image, at)
	if frame == BulkheadFrames.BROKEN:
		_stubs(image, at)
	else:
		_blade(image, at, BLADE_WIDTH[mini(frame, BulkheadFrames.SHUT)])
		if frame == BulkheadFrames.BATTERED:
			_dents(image, at)
	_caps(image, at, piece)


static func _slot(image: Image, at: Vector2i) -> void:
	_rect(image, at, Rect2i(11, 0, 10, T), FRAME)
	_rect(image, at, Rect2i(12, 0, 8, T), DEEP)
	for y: int in range(4, T, 8):
		_rect(image, at, Rect2i(15, y, 2, 2), TEAL_DARK)


static func _blade(image: Image, at: Vector2i, width: int) -> void:
	if width <= 0:
		return
	var left: int = 16 - width / 2
	for y: int in T:
		for x: int in range(left, left + width):
			_dot(image, at, Vector2i(x, y), TEAL if posmod(y - x, 8) < 2 else STEEL)
		_dot(image, at, Vector2i(left, y), STEEL_LIGHT)
		_dot(image, at, Vector2i(left + width - 1, y), SHADOW)


static func _stubs(image: Image, at: Vector2i) -> void:
	for x: int in range(11, 21):
		var top: int = 2 + jag(x, 8)
		var bottom: int = 2 + jag(x + 40, 6)
		_rect(image, at, Rect2i(x, 0, 1, top), STEEL)
		_dot(image, at, Vector2i(x, top), TORN)
		_rect(image, at, Rect2i(x, T - bottom, 1, bottom), SHADOW)
		_dot(image, at, Vector2i(x, T - bottom - 1), TORN)


static func _caps(image: Image, at: Vector2i, piece: int) -> void:
	if piece == BulkheadFrames.FIRST or piece == BulkheadFrames.SINGLE:
		_rect(image, at, Rect2i(8, 0, 16, 4), FRAME)
		_rect(image, at, Rect2i(8, 0, 16, 1), STEEL_LIGHT)
	if piece == BulkheadFrames.LAST or piece == BulkheadFrames.SINGLE:
		_rect(image, at, Rect2i(8, T - 6, 16, 6), FRAME)
		_rect(image, at, Rect2i(9, T - 5, 14, 4), STEEL)
		_rect(image, at, Rect2i(9, T - 5, 14, 1), STEEL_LIGHT)
		_rect(image, at, Rect2i(14, T - 3, 4, 1), TEAL)


static func _dents(image: Image, at: Vector2i) -> void:
	for p: Vector2i in DENTS:
		_rect(image, at, Rect2i(p, Vector2i(3, 2)), SHADOW)
		_dot(image, at, p + Vector2i(1, 0), TORN)
		_dot(image, at, p + Vector2i(0, 2), STEEL_LIGHT)

# --- pixels --------------------------------------------------------------


static func _rect(image: Image, at: Vector2i, rect: Rect2i, colour: Color) -> void:
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			_dot(image, at, Vector2i(x, y), colour)


## Sets a pixel, clipped to the 32 px cell at `at`.
static func _dot(image: Image, at: Vector2i, p: Vector2i, colour: Color) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < T and p.y < T:
		image.set_pixelv(at + p, colour)
