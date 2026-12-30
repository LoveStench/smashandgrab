class_name ItemLook
extends RefCounted
## What an item is, at a glance (owner, Draft 54): its SHAPE says what it is and
## its colour says how rare it is. The same shapes frame items on the ground, in
## the pod and stash grids and on the filter buttons
## (assets/art/loot/loot_frame.png, 20px frames in Shape order, made by
## tools/gen_loot_art.gd).

enum Shape {
	PART,
	WEAPON,
	GEAR,
	IMPLANT,
	BLUEPRINT,
	STORY,
	SUPPLY,
	MOD,
	RITUAL,
}

const ATLAS := "res://assets/art/loot/loot_frame.png"
const FRAME := 20
## Category id (the filters use these) -> shape.
const SHAPES: Dictionary[String, Shape] = {
	"component": Shape.PART,
	"weapon": Shape.WEAPON,
	"gear": Shape.GEAR,
	"implant": Shape.IMPLANT,
	"blueprint": Shape.BLUEPRINT,
	"quest_story": Shape.STORY,
	"supply": Shape.SUPPLY,
	"mod": Shape.MOD,
	"monster_part": Shape.RITUAL,
}
## Category id -> what the player reads.
const WORDS: Dictionary[String, String] = {
	"component": "crafting part",
	"weapon": "weapon",
	"gear": "gear",
	"implant": "implant",
	"blueprint": "blueprint",
	"quest_story": "bounty item",
	"supply": "supply",
	"mod": "weapon mod",
	"monster_part": "monster part",
}


## An item's category: its kind, with implants apart from worn gear, and stims
## and grenades (used in the raid, never taken home) as supplies.
static func category(item: ItemDef) -> String:
	if item.is_run_power():
		return "supply"
	if item.kind == "gear" and item.gear_slot == GearRules.IMPLANT:
		return "implant"
	return item.kind


static func shape(item: ItemDef) -> Shape:
	return SHAPES.get(category(item), Shape.PART)


## "crafting part", "implant", "helmet": the hover line's word for it.
static func word(item: ItemDef) -> String:
	if category(item) == "gear" and not item.gear_slot.is_empty():
		return item.gear_slot
	return WORDS.get(category(item), item.kind)


## The icon's frame in LootIcons. A blueprint shows what it teaches; its page
## shape says it is only the plan.
static func icon_frame(item: ItemDef, catalog: ItemCatalog) -> int:
	var made: ItemDef = catalog.item(item.unlocks) if item.kind == "blueprint" else null
	return LootIcons.frame(made.icon if made != null else item.icon)


static func region(of: Shape) -> Rect2:
	return Rect2(of * FRAME, 0, FRAME, FRAME)


## The shape as a small picture, for a filter button; null for "" (All).
static func badge(of_category: String) -> Texture2D:
	if not SHAPES.has(of_category):
		return null
	var picture := AtlasTexture.new()
	picture.atlas = load(ATLAS)
	picture.region = region(SHAPES[of_category])
	return picture
