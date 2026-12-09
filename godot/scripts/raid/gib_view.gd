class_name GibView
extends Node2D
## Draws GoreSim's flying gibs (chunks cut from each creature's sprite) in one
## _draw pass. Gibs are darkened and never glow, so they cannot read as loot
## (art bible fx_gibs). Landed gibs are stamped by the stain canvas.

const SHADE := Color(0.72, 0.72, 0.72)

## Sprite per gib source (index = source id the raid scene passes to burst()).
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


## Draws one gib on `canvas` (also used by the stain canvas to stamp landed ones).
static func draw_gib(
	canvas: CanvasItem,
	texture: Texture2D,
	at: Vector2,
	angle: float,
	region: int,
) -> void:
	var rect: Rect2 = GoreSim.gib_region(texture.get_size(), region)
	canvas.draw_set_transform(at.round(), angle)
	canvas.draw_texture_rect_region(texture, Rect2(-rect.size * 0.5, rect.size), rect, SHADE)
