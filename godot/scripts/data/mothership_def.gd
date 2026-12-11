class_name MothershipDef
extends RefCounted
## Quartermaster and freebie kit numbers from data/mothership.json (DESIGN
## §6, Drafts 29 and 30). Tuned live in F3 (Mothership tab).

const SCHEMA := {
	"free_ammo": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"ammo_lot": { "type": TYPE_INT, "min": 1.0, "max": 9999.0 },
	"ammo_lot_price": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"stim_price": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"grenade_price": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"freebie_weapon": { "type": TYPE_STRING },
	"freebie_ammo": { "type": TYPE_INT, "min": 0.0, "max": 9999.0 },
	"freebie_stims": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
	"freebie_grenades": { "type": TYPE_INT, "min": 0.0, "max": 99.0 },
}

## Ammo every launch with your own gun gets for nothing.
var free_ammo: int = 100
## Rounds in one bought ammo lot, and its price in bits.
var ammo_lot: int = 50
var ammo_lot_price: int = 15
var stim_price: int = 40
var grenade_price: int = 40
## The freebie kit (locked; its gun becomes yours on extraction).
var freebie_weapon: String = "smg"
var freebie_ammo: int = 150
var freebie_stims: int = 1
var freebie_grenades: int = 1


static func from_dict(data: Dictionary) -> MothershipDef:
	var def := MothershipDef.new()
	DataSchema.apply(def, data)
	return def


## Problems with the freebie's numbers against the player's caps.
static func cross_check(data: Dictionary, player: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var caps := {
		"freebie_ammo": "ammo_cap",
		"freebie_stims": "stim_cap",
		"freebie_grenades": "grenade_cap",
	}
	for field: String in caps:
		var cap: int = int(player.get(caps[field], 0))
		if int(data.get(field, 0)) > cap:
			problems.append(
				"%s %d is above the player's %s %d"
				% [field, int(data.get(field, 0)), caps[field], cap]
			)
	if int(data.get("free_ammo", 0)) > int(player.get("ammo_cap", 0)):
		problems.append("free_ammo is above the player's ammo_cap")
	return problems
