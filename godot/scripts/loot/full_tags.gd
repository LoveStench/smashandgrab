class_name FullTags
extends Node2D
## A small FULL tag over a stim or grenade within reach that you have no room
## for, so it reads as "come back for it" and not as broken loot (owner,
## Draft 54). Code-drawn; redraws only when the tags change.

const REACH := 56.0
const FONT_SIZE := 10
const LIFT := 13.0
const BACK := Color(0, 0, 0, 0.7)

var spots := PackedVector2Array()


func sync(loot: GroundLoot, player_pos: Vector2) -> void:
	var now := PackedVector2Array()
	if not loot.refused.is_empty():
		for i: int in loot.count:
			if loot.positions[i].distance_squared_to(player_pos) > REACH * REACH:
				continue
			if loot.refused.has(loot.item_ids[i]):
				now.append(loot.positions[i].round())
	if now != spots:
		spots = now
		queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size("FULL", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	for spot: Vector2 in spots:
		var at := Vector2(spot.x - roundf(width * 0.5), spot.y - LIFT)
		draw_rect(Rect2(at + Vector2(-2, -9), Vector2(width + 4, 11)), BACK)
		draw_string(font, at, "FULL", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
