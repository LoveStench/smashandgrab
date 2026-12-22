class_name ModDef
extends RefCounted
## One weapon mod from data/mods/<id>.json (Draft 58): the slot it goes in,
## the guns it fits and what it changes. Common and uncommon mods change a
## number; rare and epic ones add a behaviour (a WeaponDef field the gun did
## not have). WeaponMods does the sums. Its name, rarity and recipe are on the
## item of the same id.

## The slots on a gun, in the order they open.
const SLOTS: Array[String] = ["muzzle", "feed", "utility", "signature"]
## Flesh guns take their own mods, and call the same slots something else.
const FLESH_NAMES: Array[String] = ["mouth", "gut", "nerve", "signature"]
const SIGNATURE := 3
const METAL := "metal"
const FLESH := "flesh"
## What `scale` can name: the gun fields each one multiplies.
const GROUPS := {
	"damage": [
		"damage",
		"stick_damage",
		"stick_blast_damage",
		"bomblet_damage",
		"puddle_dps",
		"splinter_damage",
		"burn_dps",
		"plague_dps",
	],
	"rate": ["fire_rate", "spin_rate", "turret_rate"],
	"range": ["max_range", "range_min"],
	"size": ["blast_radius", "bomblet_radius", "puddle_radius", "arc_degrees", "line_width"],
	"shot_size": ["shot_radius"],
	"knockback": ["knockback"],
}
## Waits a faster gun makes shorter.
const WAITS: Array[String] = ["charge_seconds", "volley_pause"]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"slot": { "type": TYPE_STRING, "values": SLOTS },
	"fits": { "type": TYPE_STRING },
	"text": { "type": TYPE_STRING },
	"modes": { "type": TYPE_ARRAY, "optional": true },
	"needs": { "type": TYPE_ARRAY, "optional": true },
	"without": { "type": TYPE_ARRAY, "optional": true },
	"scale": { "type": TYPE_DICTIONARY, "optional": true },
	"add": { "type": TYPE_DICTIONARY, "optional": true },
	"set": { "type": TYPE_DICTIONARY, "optional": true },
	"splinter_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
}
const TEXT_MAX := 90

var id: String = ""
var slot: String = ""
## "metal", "flesh", or the one gun a signature mod is made for.
var fits: String = ""
var text: String = ""
## Fire modes it works with (empty for all), gun fields that must be above 0,
## and ones that must not be.
var modes: Array = []
var needs: Array = []
var without: Array = []
## Group -> factor, then gun field -> what is added, or what it becomes.
var scale: Dictionary = { }
var add: Dictionary = { }
var set_to: Dictionary = { }
## Splinters do this share of the gun's damage.
var splinter_share: float = 0.0


static func from_dict(data: Dictionary) -> ModDef:
	var def := ModDef.new()
	var plain: Dictionary = data.duplicate()
	def.set_to = plain.get("set", { })
	plain.erase("set")
	DataSchema.apply(def, plain)
	return def


func slot_index() -> int:
	return SLOTS.find(slot)


## True if the mod does something on `gun`.
func fits_gun(gun: WeaponDef) -> bool:
	if gun == null:
		return false
	if fits == METAL or fits == FLESH:
		if gun.flesh != (fits == FLESH):
			return false
	elif gun.kill_id() != fits:
		return false
	if not modes.is_empty() and not modes.has(gun.mode):
		return false
	for field: String in needs:
		if float(gun.get(field)) <= 0.0:
			return false
	for field: String in without:
		if float(gun.get(field)) > 0.0:
			return false
	return true


## "MUZZLE", or "MOUTH" on a flesh gun.
static func slot_name(index: int, flesh: bool) -> String:
	return (FLESH_NAMES if flesh else SLOTS)[index].to_upper()


## Rules the schema cannot express; one message per problem. `guns` are the
## weapon ids there are.
static func cross_check(data: Dictionary, guns: PackedStringArray) -> PackedStringArray:
	var problems := PackedStringArray()
	var made_for: String = str(data.get("fits", ""))
	var signature: bool = data.get("slot", "") == SLOTS[SIGNATURE]
	if signature != (made_for != METAL and made_for != FLESH):
		problems.append("a signature mod fits one gun, and only a signature mod does")
	if signature and not guns.has(made_for):
		problems.append("fits '%s', which is not a gun" % made_for)
	var words: String = str(data.get("text", ""))
	if words.is_empty() or words.length() > TEXT_MAX:
		problems.append("text must be 1 to %d characters" % TEXT_MAX)
	for group: Variant in _part(data, "scale"):
		if not GROUPS.has(group):
			problems.append("scale '%s' is not one of the groups" % group)
	for part: String in ["add", "set"]:
		for field: Variant in _part(data, part):
			if not WeaponDef.SCHEMA.has(field):
				problems.append("%s '%s' is not a gun field" % [part, field])
	for part: String in ["needs", "without"]:
		for field: Variant in data.get(part, []):
			if not WeaponDef.SCHEMA.has(field):
				problems.append("%s '%s' is not a gun field" % [part, field])
	for mode: Variant in data.get("modes", []):
		if not WeaponDef.MODES.has(mode):
			problems.append("mode '%s' is not a fire mode" % mode)
	if _part(data, "scale").is_empty() and _part(data, "add").is_empty():
		if _part(data, "set").is_empty():
			problems.append("it changes nothing")
	return problems


static func _part(data: Dictionary, field: String) -> Dictionary:
	return data[field] if data.get(field) is Dictionary else { }
