class_name GibView
extends Node2D
## Draws GoreSim's flying gibs in one _draw pass: pieces of creatures (a row of
## art_gore_pieces each) and chunks cut from a broken container's sprite. They
## never glow, so they cannot read as loot (art bible fx_gibs). Landed gibs are
## stamped by the stain canvas.

const PIECES_SHEET := preload("res://assets/art/raid/gore_pieces.png")
const PIECE := 24
## The creatures of the sheet, top to bottom.
const ROWS: Array[String] = [
	"swarmer",
	"spitter",
	"drifter",
	"bloater",
	"lasso",
	"howler",
	"brute",
	"follower",
	"nest",
]
## Container chunks are darkened; the pieces are drawn dark enough.
const SHADE := Color(0.72, 0.72, 0.72)

## Sprite per gib source (index = source id the raid scene passes to burst()):
## the creatures' rows of pieces first, then the containers.
var textures: Array[Texture2D] = []
var _gore: GoreSim


func sync(gore: GoreSim) -> void:
	_gore = gore
	queue_redraw()


func _draw() -> void:
	if _gore == null:
		return
	for i: int in _gore.gib_count:
		var source: int = _gore.gib_sources[i]
		if source >= textures.size():
			continue
		draw_gib(
			self,
			textures[source],
			_gore.gib_positions[i],
			_gore.gib_angles[i],
			_gore.gib_regions[i],
		)
	draw_set_transform(Vector2.ZERO)


## The pieces creature `id` comes apart into (a swarmer's if it has none).
static func pieces_of(id: String) -> Texture2D:
	var row := AtlasTexture.new()
	row.atlas = PIECES_SHEET
	row.region = Rect2(0, maxi(ROWS.find(id), 0) * PIECE, PIECE * GoreSim.PIECES, PIECE)
	return row


## Draws one gib on `canvas` (also used by the stain canvas to stamp landed ones).
static func draw_gib(
	canvas: CanvasItem,
	texture: Texture2D,
	at: Vector2,
	angle: float,
	region: int,
) -> void:
	var size: Vector2 = texture.get_size()
	var is_piece: bool = size == Vector2(PIECE * GoreSim.PIECES, PIECE)
	var rect: Rect2 = (
		Rect2(region * PIECE, 0, PIECE, PIECE)
		if is_piece
		else GoreSim.gib_region(size, region % GoreSim.GIB_REGIONS)
	)
	canvas.draw_set_transform(at.round(), angle)
	canvas.draw_texture_rect_region(
		texture,
		Rect2(-rect.size * 0.5, rect.size),
		rect,
		Color.WHITE if is_piece else SHADE,
	)
