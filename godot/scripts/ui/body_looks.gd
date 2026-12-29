class_name BodyLooks
extends RefCounted
## The character on the LAUNCH BAY (assets/art/loot/body_parts.png, 128x224 frames left
## to right, modelled in tools/blender/items.py): the bare body with its cyborg face,
## then what each worn piece changes, in GearRules.PIECES order at common, uncommon,
## rare and epic. With all four on it is the marine of the raid.

const ATLAS := "res://assets/art/loot/body_parts.png"
const SIZE := Vector2i(128, 224)
## Drawn in this order, so gauntlets sit over the armour's sleeves.
const LAYERS: Array[int] = [1, 2, 3, 0]


static func region(piece: int, tier: int) -> Rect2:
	var frame: int = 1 + piece * GearRules.TIERS + tier
	return Rect2(frame * SIZE.x, 0, SIZE.x, SIZE.y)


static func bare() -> Rect2:
	return Rect2(Vector2.ZERO, SIZE)
