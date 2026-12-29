class_name MothershipDef
extends RefCounted
## Quartermaster and freebie kit numbers from data/mothership.json (DESIGN
## §6, Drafts 29 and 30). Tuned live in F3 (Mothership tab).

const SCHEMA := {
	"stim_price": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"grenade_price": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"freebie_weapon": { "type": TYPE_STRING },
	"freebie_second_weapon": { "type": TYPE_STRING },
	"freebie_stims": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"freebie_grenades": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"own_stims": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"own_grenades": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
}

var stim_price: int = 40
var grenade_price: int = 40
## The freebie kit (locked; its gun becomes yours on extraction).
var freebie_weapon: String = "smg"
## The kit's second gun once Mabel issues it (her big unlock, Draft 52);
## Upgrades sets `second_issued`, never the data.
var freebie_second_weapon: String = "bay_shotgun"
var second_issued: bool = false
var freebie_stims: int = 1
var freebie_grenades: int = 1
## Free with your own kit, on top of what you buy (Draft 85).
var own_stims: int = 0
var own_grenades: int = 0


static func from_dict(data: Dictionary) -> MothershipDef:
	var def := MothershipDef.new()
	DataSchema.apply(def, data)
	return def


## The freebie kit's guns: the SMG, and the second one if it is issued.
func freebie_guns() -> PackedStringArray:
	var guns := PackedStringArray([freebie_weapon])
	if second_issued:
		guns.append(freebie_second_weapon)
	return guns


## Problems with the free supplies' numbers against the player's caps.
static func cross_check(data: Dictionary, player: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var caps := {
		"freebie_stims": "stim_cap",
		"freebie_grenades": "grenade_cap",
		"own_stims": "stim_cap",
		"own_grenades": "grenade_cap",
	}
	for field: String in caps:
		var cap: int = int(player.get(caps[field], 0))
		if int(data.get(field, 0)) > cap:
			problems.append(
				"%s %d is above the player's %s %d"
				% [field, int(data.get(field, 0)), caps[field], cap]
			)
	return problems
