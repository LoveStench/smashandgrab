class_name GunLooks
extends RefCounted
## Each gun's picture for the LAUNCH BAY and the BENCH (assets/art/loot/gun_looks.png,
## 56x24 frames left to right, made by tools/gen_gun_art.gd).

const ATLAS := "res://assets/art/loot/gun_looks.png"
const SIZE := Vector2i(56, 24)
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
]


## The picture of a gun, or of any other item its loot icon; null for neither.
static func picture(item: ItemDef) -> Texture2D:
	if item == null:
		return null
	var drawn: Texture2D = gun(item.weapon)
	return drawn if drawn != null else LootIcons.texture(LootIcons.frame(item.icon))


## The picture of a weapon by its own id; null if it has none.
static func gun(weapon_id: String) -> Texture2D:
	var at: int = NAMES.find(weapon_id)
	if at < 0:
		return null
	var found := AtlasTexture.new()
	found.atlas = load(ATLAS)
	found.region = Rect2(at * SIZE.x, 0, SIZE.x, SIZE.y)
	return found
