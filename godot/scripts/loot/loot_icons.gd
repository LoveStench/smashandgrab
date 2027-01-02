class_name LootIcons
extends RefCounted
## Frame order of the loot icons (frames left to right, modelled in
## tools/blender/items.py). There is a sheet for each size they are shown at, 16 px
## times 1 to 4, so a big one has more in it and none is stretched. Items name their
## icon in data; the lint-time test checks every icon is here.

const ATLAS := "res://assets/art/loot/loot_icons.png"
const FRAME := 16
## Times 16 px -> the sheet drawn at that size.
const SHEETS: Dictionary[int, Texture2D] = {
	1: preload("res://assets/art/loot/loot_icons.png"),
	2: preload("res://assets/art/loot/loot_icons_32.png"),
	3: preload("res://assets/art/loot/loot_icons_48.png"),
	4: preload("res://assets/art/loot/loot_icons_64.png"),
}
const NAMES: Array[String] = [
	"bits",
	"revolver",
	"stim",
	"grenade",
	"scrap_plating",
	"servo_motor",
	"gyro_core",
	"reagent_vial",
	"catalyst_ampoule",
	"volatile_isotope",
	"tissue_sample",
	"glandular_sac",
	"neural_cluster",
	"gold_filament",
	"reliquary_shard",
	"star_pearl",
	"rifle",
	"smg",
	"shotgun",
	"blueprint",
	"flight_recorder",
	"rpg",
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
	"helmet_common",
	"helmet_uncommon",
	"helmet_rare",
	"helmet_epic",
	"armour_common",
	"armour_uncommon",
	"armour_rare",
	"armour_epic",
	"gauntlets_common",
	"gauntlets_uncommon",
	"gauntlets_rare",
	"gauntlets_epic",
	"boots_common",
	"boots_uncommon",
	"boots_rare",
	"boots_epic",
	"adrenal_common",
	"adrenal_uncommon",
	"adrenal_rare",
	"adrenal_epic",
	"clot_common",
	"clot_uncommon",
	"clot_rare",
	"clot_epic",
	"heart_common",
	"heart_uncommon",
	"heart_rare",
	"heart_epic",
	"lure_common",
	"lure_uncommon",
	"lure_rare",
	"lure_epic",
	"stim_gland_common",
	"stim_gland_uncommon",
	"stim_gland_rare",
	"stim_gland_epic",
	"nerve_common",
	"nerve_uncommon",
	"nerve_rare",
	"nerve_epic",
	"long_barrel",
	"wide_bore",
	"scorcher",
	"splitter",
	"quick_feed",
	"heavy_load",
	"fifth_round",
	"bloodrush",
	"heavy_grip",
	"bit_sifter",
	"tractor_coil",
	"kickback",
	"slug_press",
	"cluster_warhead",
	"barbed_tongue",
	"flywheel",
	"bank_shot",
	"winch",
	"daisy_chain",
	"overload",
	"motherlode",
	"long_tongue",
	"rotting_bite",
	"fat_reserves",
	"second_stomach",
	"thick_nerve",
	"leech_cord",
	"part_rust",
	"part_glass",
	"part_meat",
	"black_heart",
	"quiet_heart",
	"burning_psalm",
	"grave_needle",
	"long_hunger",
	"third_bell",
	"crown_of_teeth",
	"club_plate",
	"venom_gland",
	"merc_core",
	"scorpion_hood",
	"scorpion_carapace",
	"scorpion_grips",
	"scorpion_legs",
	"filtration_chip",
]


## Atlas frame for an icon id; 0 (bits) if unknown.
static func frame(icon: String) -> int:
	return maxi(NAMES.find(icon), 0)


## The sheet nearest to `zoom` times 16 px.
static func step(zoom: float) -> int:
	return clampi(roundi(zoom), 1, SHEETS.size())


## Where frame `at` is on the sheet of `size_step`.
static func region(at: int, size_step: int) -> Rect2:
	var side: float = FRAME * size_step
	return Rect2(at * side, 0, side, side)


## One icon by its frame, `size_step` times 16 px.
static func texture(at: int, size_step: int = 1) -> Texture2D:
	var found := AtlasTexture.new()
	found.atlas = SHEETS[size_step]
	found.region = region(at, size_step)
	return found
