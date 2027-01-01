class_name ItemDef
extends RefCounted
## One item from data/items/<id>.json (DESIGN §9, Draft 17). Rarity is fixed
## on the definition: stacks key on the id alone. Run power (bits,
## stims, grenades) applies on pickup and never becomes a carried instance;
## everything else is take-home loot sorted on the pod screen.

const RUN_POWER_KINDS: Array[String] = ["bits", "stim", "grenade"]
const TAKE_HOME_KINDS: Array[String] = [
	"component",
	"weapon",
	"gear",
	"mod",
	"blueprint",
	"quest_story",
	"monster_part",
]
const KINDS: Array[String] = [
	"bits",
	"stim",
	"grenade",
	"component",
	"weapon",
	"gear",
	"mod",
	"blueprint",
	"quest_story",
	"monster_part",
]
## Longest flavour line the hover boxes fit on one line.
const FLAVOUR_MAX := 64
const FAMILIES: Array[String] = ["mechanical", "chemical", "organic", "precious"]
## What the game uses an item for; every item names at least one.
const USES: Array[String] = ["craft", "quest", "unlock", "recycle", "consume", "equip", "ritual"]
## Monster parts come in three strains; a black heart has none (Draft 59).
const STRAINS: Array[String] = ["rust", "glass", "meat"]
const GEAR_SLOTS: Array[String] = ["helmet", "armour", "gauntlets", "boots", "implant"]
const SCHEMA := {
	"id": { "type": TYPE_STRING },
	"name": { "type": TYPE_STRING },
	"flavour": { "type": TYPE_STRING },
	"kind": { "type": TYPE_STRING, "values": KINDS },
	"rarity": { "type": TYPE_STRING, "values": Rarity.NAMES },
	"family": { "type": TYPE_STRING, "values": FAMILIES, "optional": true },
	"stack": { "type": TYPE_INT, "min": 1.0, "max": 99999.0 },
	"recycle_bits": { "type": TYPE_INT, "min": 0.0, "max": 100000.0 },
	"uses": { "type": TYPE_ARRAY, "values": USES, "min_items": 1 },
	"icon": { "type": TYPE_STRING },
	"power": { "type": TYPE_FLOAT, "min": 0.0, "max": 10000.0, "optional": true },
	"weapon": { "type": TYPE_STRING, "optional": true },
	"blueprint": { "type": TYPE_STRING, "optional": true },
	"recipe": { "type": TYPE_DICTIONARY, "optional": true },
	"unlocks": { "type": TYPE_STRING, "optional": true },
	"gear_slot": { "type": TYPE_STRING, "values": GEAR_SLOTS, "optional": true },
	"gear_type": { "type": TYPE_STRING, "optional": true },
	"stat": { "type": TYPE_STRING, "optional": true },
	"amount": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0, "optional": true },
	"strain": { "type": TYPE_STRING, "values": STRAINS, "optional": true },
	"ritual_only": { "type": TYPE_BOOL, "optional": true },
	"trophy": { "type": TYPE_BOOL, "optional": true },
	"first_only": { "type": TYPE_BOOL, "optional": true },
	"gear_set": { "type": TYPE_STRING, "optional": true },
}

var id: String = ""
var name: String = ""
## One short line of flavour, shown second when an item is hovered (owner
## feedback 2026-12-11); at most FLAVOUR_MAX characters so it fits one line.
var flavour: String = ""
var kind: String = ""
var rarity: String = "common"
var tier: int = 0
var family: String = ""
var stack: int = 1
## Bits per unit when recycled on the pod screen.
var recycle_bits: int = 0
var uses: PackedStringArray = PackedStringArray()
## Icon id in the loot icon atlas.
var icon: String = ""
## Run power per unit: stims, grenades, bits.
var power: float = 0.0
## Weapons: the data/weapons file, the blueprint item, and component id -> count.
## A found-only gun (Last Resort) has neither blueprint nor recipe.
var weapon: String = ""
var blueprint: String = ""
var recipe: Dictionary = { }
## Blueprints: the item id they let the player craft.
var unlocks: String = ""
## Gear: where it is worn, which kind it is (no two implants of one kind), and
## its own always-on effect (GearRules.STATS).
var gear_slot: String = ""
var gear_type: String = ""
var stat: String = ""
var amount: float = 0.0
## Monster parts: the strain, which pulls a ritual towards a biome.
var strain: String = ""
## Only a Deepening gives it (and its blueprint): it is in no loot group.
var ritual_only: bool = false
## Torn off one creature (scorpion.json), or made from what was, or the plan for that:
## it is in no loot table and no shop.
var trophy: bool = false
## Only making a piece takes this part: the fabricator's copies do without it.
var first_only: bool = false
## Gear: the set it is one of (GearRules.sets), or "".
var gear_set: String = ""


static func from_dict(data: Dictionary) -> ItemDef:
	var def := ItemDef.new()
	var plain: Dictionary = data.duplicate()
	def.uses = PackedStringArray(plain.get("uses", []))
	plain.erase("uses")
	DataSchema.apply(def, plain)
	def.tier = maxi(Rarity.index(def.rarity), 0)
	if def.kind == "quest_story":
		def.tier = Rarity.QUEST
	return def


func is_run_power() -> bool:
	return RUN_POWER_KINDS.has(kind)


## A gun, gear or mod that is only ever found, never crafted.
func is_found_only() -> bool:
	return is_craftable_kind() and blueprint.is_empty() and recipe.is_empty()


## Something the bench can make (a gun, gear or a mod, whose data/mods file
## has the item's own id).
func is_craftable_kind() -> bool:
	return kind == "weapon" or kind == "gear" or kind == "mod"


func recyclable() -> bool:
	return uses.has("recycle") and kind != "quest_story"


## Rules the schema cannot express, for one file; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var kind_name: String = data.get("kind", "")
	var item_uses: Array = data.get("uses", [])
	if RUN_POWER_KINDS.has(kind_name):
		if float(data.get("power", 0.0)) <= 0.0:
			problems.append("run power '%s' needs 'power' above 0" % kind_name)
		if not item_uses.has("consume"):
			problems.append("run power '%s' needs the use 'consume'" % kind_name)
	elif item_uses.has("consume"):
		problems.append("only run power can have the use 'consume'")
	var text: String = str(data.get("flavour", ""))
	if text.strip_edges().is_empty():
		problems.append("flavour must not be empty")
	elif text.length() > FLAVOUR_MAX:
		problems.append("flavour is %d characters (at most %d)" % [text.length(), FLAVOUR_MAX])
	_check_kind_fields(data, kind_name, problems)
	return problems


static func _check_kind_fields(
	data: Dictionary,
	kind_name: String,
	problems: PackedStringArray,
) -> void:
	if kind_name == "component" and not data.has("family"):
		problems.append("a component needs a 'family'")
	if kind_name == "weapon" and not data.has("weapon"):
		problems.append("a weapon needs 'weapon'")
	if kind_name == "gear":
		_check_gear_fields(data, problems)
	if kind_name == "weapon" or kind_name == "gear" or kind_name == "mod":
		if data.has("blueprint") != data.has("recipe"):
			problems.append(
				"a %s needs both 'blueprint' and 'recipe', or neither (found only)" % kind_name
			)
		for component: Variant in (data.get("recipe", { }) as Dictionary):
			var amount: Variant = data["recipe"][component]
			if (
				typeof(amount) != TYPE_FLOAT or float(amount) < 1.0
				or float(amount) != floorf(amount)
			):
				problems.append(
					"recipe count for '%s' must be a whole number of at least 1" % component
				)
	if (kind_name == "monster_part") != item_has(data, "ritual"):
		problems.append("monster parts, and only they, have the use 'ritual'")
	if data.has("strain") and kind_name != "monster_part":
		problems.append("only a monster part has a 'strain'")
	if kind_name == "blueprint" and not data.has("unlocks"):
		problems.append("a blueprint needs 'unlocks' (the item it crafts)")
	if kind_name == "quest_story":
		if (data.get("uses", []) as Array).has("recycle") or int(data.get("recycle_bits", 0)) != 0:
			problems.append("a story quest item cannot be recycled")
		if not (data.get("uses", []) as Array).has("quest"):
			problems.append("a story quest item needs the use 'quest'")


static func item_has(data: Dictionary, use: String) -> bool:
	return (data.get("uses", []) as Array).has(use)


static func _check_gear_fields(data: Dictionary, problems: PackedStringArray) -> void:
	for field: String in ["gear_slot", "gear_type", "stat", "amount"]:
		if not data.has(field):
			problems.append("gear needs '%s'" % field)
	if not GearRules.STATS.has(data.get("stat", "")):
		problems.append("gear stat '%s' is not one of the gear stats" % data.get("stat", ""))
	if Rarity.index(str(data.get("rarity", ""))) >= GearRules.TIERS:
		problems.append("there is no prismatic gear")
