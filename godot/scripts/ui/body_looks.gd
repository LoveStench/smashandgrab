class_name BodyLooks
extends RefCounted
## The character on the LAUNCH BAY (assets/art/loot/body_parts.png, 64x112 frames left
## to right, made by tools/gen_body_art.gd): the bare body, then each worn piece
## in GearRules.PIECES order at common, uncommon, rare and epic.

const ATLAS := "res://assets/art/loot/body_parts.png"
const SIZE := Vector2i(64, 112)
## The sheet is taller than a frame, to sit on the 32px grid.
const SHEET_HEIGHT := 128
## Drawn in this order, so gauntlets sit over the armour's sleeves.
const LAYERS: Array[int] = [1, 2, 3, 0]


static func region(piece: int, tier: int) -> Rect2:
	var frame: int = 1 + piece * GearRules.TIERS + tier
	return Rect2(frame * SIZE.x, 0, SIZE.x, SIZE.y)


static func bare() -> Rect2:
	return Rect2(Vector2.ZERO, SIZE)
