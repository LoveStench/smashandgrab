class_name EntryHull
extends Node2D
## The hull of the biome you land in (Drafts 90 and 91): it is part of the hulk and
## grows with it, coming out of the picture where the ship will hit and spreading
## from there. After the hit it is torn open and you fly on in through the hole.

const SHEET := "res://assets/art/entry/hull_%s.png"
const BIOMES: Array[String] = ["industrial", "science", "flesh", "biodome"]
const SCREEN := Vector2(960, 540)
## The torn hull, further down the sheet.
const TORN_Y := 544.0
## Its size as the ship hits it, 1 filling the view.
const HIT := 1.12
## It comes out of the hulk between these two sizes.
const SHOWS := Vector2(0.3, 0.85)
## At first it is as dark as the hulk.
const FAR := Color(0.42, 0.42, 0.48)
## How gently it gives way to the hulk round it, as a share of its size.
const SOFT := 0.7
const HOLE_ZOOM := 2.6
const CELLS := Vector2i(16, 9)

var level: EntryLevel

var _hull: Texture2D
## The sheet laid over a grid, so each corner has its own light: from -1 to 1.
var _corners := PackedVector2Array()
var _uvs := PackedVector2Array()
var _faces := PackedInt32Array()


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	_hull = load(SHEET % biome_of(level.landing()))
	_make_grid()


func sync(_delta: float) -> void:
	queue_redraw()


## The hull to go through; a biome with none of its own gets the first.
static func biome_of(biome: String) -> String:
	return biome if BIOMES.has(biome) else BIOMES[0]


## Its size now: always the same share of the hulk's.
func zoom() -> float:
	return HIT * level.backdrop().hulk_scale() / EntryBackdrop.HULK_TO


## How much of it shows over the hulk, 0 to 1.
func shown() -> float:
	return smoothstep(SHOWS.x, SHOWS.y, zoom())


func _draw() -> void:
	var seq: EntrySequence = level.sequence
	if seq.phase >= EntrySequence.Phase.IMPACT:
		var t: float = seq.progress()
		_draw_torn(HIT * pow(HOLE_ZOOM / HIT, t * t))
	elif seq.boost() > 0.0 and shown() > 0.0:
		_draw_whole()


func _draw_whole() -> void:
	var middle: Vector2 = level.backdrop().vanish()
	var half: Vector2 = SCREEN * zoom() * 0.5
	var out: float = shown()
	var tint: Color = FAR.lerp(Color.WHITE, out)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	for corner: Vector2 in _corners:
		points.append(middle + corner * half)
		# The corners of the sheet are sqrt(2) out; all of it shows at the end.
		var reach: float = out * (sqrt(2.0) + SOFT)
		colours.append(Color(tint, clampf((reach - corner.length()) / SOFT, 0.0, 1.0)))
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		_faces,
		points,
		colours,
		_uvs,
		PackedInt32Array(),
		PackedFloat32Array(),
		_hull.get_rid(),
	)


func _draw_torn(size_scale: float) -> void:
	var size: Vector2 = SCREEN * size_scale
	var middle: Vector2 = SCREEN * 0.5
	draw_texture_rect_region(
		_hull,
		Rect2((middle - size * 0.5).round(), size.round()),
		Rect2(Vector2(0.0, TORN_Y), SCREEN),
	)


func _make_grid() -> void:
	var across: int = CELLS.x + 1
	for y: int in CELLS.y + 1:
		for x: int in across:
			var share := Vector2(x, y) / Vector2(CELLS)
			_corners.append(share * 2.0 - Vector2.ONE)
			_uvs.append(share * SCREEN / _hull.get_size())
	for y: int in CELLS.y:
		for x: int in CELLS.x:
			var k: int = y * across + x
			_faces.append_array([k, k + 1, k + across, k + 1, k + across + 1, k + across])
