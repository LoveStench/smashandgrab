class_name QuestGlow
extends Node2D
## The glow under a bounty's item on the floor (art bible fx_quest_glow; Draft 101):
## the prize's glow, in the teal of a quest. Its beam is GroundLootView's.

const RINGS := 3
const FIRST_RING := 26.0
const RING_STEP := 14.0
const BEATS_PER_SECOND := 0.7

var _spots := PackedVector2Array()
var _time: float = 0.0


func sync(loot: GroundLoot, delta: float) -> void:
	_time += delta
	var had: int = _spots.size()
	_spots = spots_of(loot)
	if had > 0 or not _spots.is_empty():
		queue_redraw()


## Where bounty items lie now. Whole-array searches, so an ordinary floor costs one.
static func spots_of(loot: GroundLoot) -> PackedVector2Array:
	var found := PackedVector2Array()
	var i: int = loot.tiers.find(Rarity.QUEST)
	while i >= 0 and i < loot.count:
		if loot.item_ids[i] != GroundLoot.BITS:
			found.append(loot.positions[i])
		i = loot.tiers.find(Rarity.QUEST, i + 1)
	return found


func _draw() -> void:
	var swell: float = 0.5 + 0.5 * sin(_time * TAU * BEATS_PER_SECOND)
	var colour := Color(Rarity.QUEST_COLOR, 0.07 + 0.05 * swell)
	for at: Vector2 in _spots:
		for ring: int in RINGS:
			draw_circle(at, FIRST_RING + ring * RING_STEP + swell * 5.0, colour)
