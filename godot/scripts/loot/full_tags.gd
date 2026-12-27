class_name FullTags
extends Node2D
## A small FULL tag over a stim or grenade within reach that you have no room
## for, so it reads as "come back for it" and not as broken loot (owner,
## Draft 54). Code-drawn; redraws only when the tags change.

const REACH := 56.0
const LIFT := 11.0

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
	for spot: Vector2 in spots:
		WorldTag.draw(self, spot - Vector2(0, LIFT), "FULL")
