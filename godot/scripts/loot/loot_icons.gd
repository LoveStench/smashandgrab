class_name LootIcons
extends RefCounted
## Frame order of the loot icon atlas (assets/art/loot/loot_icons.png, 16px
## frames left to right, made by tools/gen_loot_art.gd). Items name their
## icon in data; the lint-time test checks every icon is here.

const ATLAS := "res://assets/art/loot/loot_icons.png"
const FRAME := 16
const NAMES: Array[String] = [
	"bits",
	"ammo_box",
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
]


## Atlas frame for an icon id; 0 (bits) if unknown.
static func frame(icon: String) -> int:
	return maxi(NAMES.find(icon), 0)
