class_name PropTops
extends Node2D
## The parts of tall things (crates, props, vending machines, the prize) that
## rise above their own tile, drawn again over the creatures and the player,
## so whatever stands behind one is behind it (Draft 81). The whole thing is
## drawn below them by its own view; this only adds the top. When the player
## stands behind a top it goes see-through.

const FADE := 0.45
## Half the player's drawn size: a top this close over them fades.
const PLAYER_HALF := Vector2(12, 12)

var _tops: Dictionary[StringName, Top] = { }


class Top:
	var texture: Texture2D
	var rect: Rect2
	var region: Rect2
	var tint := Color.WHITE
	var faded: bool = false


## Sets the top of thing `id`: the part of its picture above `floor_y` (the
## top edge of its tile). A picture that stays below it has none.
func put(
	id: StringName,
	texture: Texture2D,
	rect: Rect2,
	region: Rect2,
	floor_y: float,
	tint: Color = Color.WHITE,
) -> void:
	var height: float = floor_y - rect.position.y
	if height <= 0.0:
		drop(id)
		return
	var top: Top = _tops.get(id)
	if top == null:
		top = Top.new()
		_tops[id] = top
	top.texture = texture
	top.rect = Rect2(rect.position, Vector2(rect.size.x, height))
	top.region = Rect2(region.position, Vector2(region.size.x, height))
	top.tint = tint
	queue_redraw()


func drop(id: StringName) -> void:
	if _tops.erase(id):
		queue_redraw()


## Fades the tops the player is behind.
func sync(player_at: Vector2) -> void:
	var player_box := Rect2(player_at - PLAYER_HALF, PLAYER_HALF * 2.0)
	for top: Top in _tops.values():
		var behind: bool = top.rect.intersects(player_box)
		if behind != top.faded:
			top.faded = behind
			queue_redraw()


func count() -> int:
	return _tops.size()


func is_faded(id: StringName) -> bool:
	return _tops.has(id) and _tops[id].faded


func _draw() -> void:
	for top: Top in _tops.values():
		var tint: Color = top.tint
		if top.faded:
			tint.a *= FADE
		draw_texture_rect_region(top.texture, top.rect, top.region, tint)


## The dark patch under a solid thing: exactly the tiles it blocks.
static func draw_shadow(canvas: CanvasItem, bounds: Rect2) -> void:
	canvas.draw_rect(bounds.grow(1.0), Color(0, 0, 0, 0.3))
	canvas.draw_rect(bounds, Color(0, 0, 0, 0.3))
