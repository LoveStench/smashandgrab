class_name GunLooks
extends RefCounted
## Each gun's picture for the LAUNCH BAY, the BENCH and the HUD: 56x24 frames left to
## right, modelled in tools/blender/items.py, with a sheet for each size from 1 to 4
## times that.

const SIZE := Vector2i(56, 24)
const SHEETS: Dictionary[int, Texture2D] = {
	1: preload("res://assets/art/loot/gun_looks.png"),
	2: preload("res://assets/art/loot/gun_looks_2.png"),
	3: preload("res://assets/art/loot/gun_looks_3.png"),
	4: preload("res://assets/art/loot/gun_looks_4.png"),
}
const NAMES: Array[String] = [
	"smg",
	"rifle",
	"shotgun",
	"bay_shotgun",
	"rpg",
	"revolver",
	"minigun",
	"nailgun",
	"flamethrower",
	"sawn_off",
	"rail_lance",
	"saw_launcher",
	"harpoon_cannon",
	"hand_cannon",
	"grenade_launcher",
	"cluster_mortar",
	"mine_layer",
	"drop_turret",
	"tar_gun",
	"arc_gun",
	"plague_darts",
	"prospector",
	"siren_gun",
	"maw",
	"spine_thrower",
	"bile_gland",
	"brood_sac",
	"optic_nerve",
	"heartstring",
	"tail_blade",
]


## The picture of a gun, or of any other item its loot icon; null for neither.
static func picture(item: ItemDef) -> Texture2D:
	if item == null:
		return null
	var drawn: Texture2D = gun(item.weapon)
	return drawn if drawn != null else LootIcons.texture(LootIcons.frame(item.icon))


## Where frame `at` is on the sheet of `size_step`.
static func region(at: int, size_step: int) -> Rect2:
	var side: Vector2 = Vector2(SIZE) * size_step
	return Rect2(Vector2(at * side.x, 0), side)


## The picture of a weapon by its own id; null if it has none.
static func gun(weapon_id: String, size_step: int = 1) -> Texture2D:
	var at: int = NAMES.find(weapon_id)
	if at < 0:
		return null
	var found := AtlasTexture.new()
	found.atlas = SHEETS[size_step]
	found.region = region(at, size_step)
	return found
