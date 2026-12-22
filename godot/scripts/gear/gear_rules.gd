class_name GearRules
extends RefCounted
## What gear can do (gear.json, Draft 53): where each piece is worn, the
## random buffs and how big each is per rarity, and how the numbers read.
## A piece's own effect (`stat`, `amount`) is on its item; every copy also
## carries `buff_count` different random buffs (GearRolls), sized by rarity.

## Worn places in order: the four pieces, then the implant sockets.
const PIECES: Array[String] = ["helmet", "armour", "gauntlets", "boots"]
const IMPLANT := "implant"
const MAX_IMPLANTS := 4
const WORN_SLOTS := 8
## Common to epic; there is no prismatic gear.
const TIERS := 4
## Stat -> how its amount reads. Shares are stored as fractions (0.05 = 5%).
const STATS := {
	"oxygen": "+%d s oxygen",
	"armour": "%d%% less damage taken",
	"fire_rate": "+%d%% fire rate",
	"dash": "%d%% longer dash",
	"adrenal": "+%d%% damage for a second after a dash",
	"clot": "Heal 1 health every %d kills",
	"heart": "Once a raid, get up again with %d health",
	"magnet": "+%d%% magnet reach",
	"stim": "Stims heal %d%% more",
	"nerve": "When hurt, shock nearby creatures for %d",
	"damage": "+%d%% damage",
	"max_health": "+%d max health",
	"grenade": "+%d%% blast size",
	"melee": "+%d%% melee damage",
	"bits": "+%d%% bits found",
}
const FLAT_STATS: Array[String] = ["oxygen", "clot", "heart", "nerve", "max_health"]
const SCHEMA := {
	"buff_count": { "type": TYPE_INT, "min": 0.0, "max": 4.0 },
	"implant_slots": { "type": TYPE_INT, "min": 0.0, "max": MAX_IMPLANTS },
	"adrenal_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"nerve_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 480.0 },
	"nerve_cooldown": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"max_armour": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.9 },
	"buffs": { "type": TYPE_DICTIONARY },
}

var buff_count: int = 2
## Implant sockets open without the Doctor's upgrades.
var implant_slots: int = 2
var adrenal_seconds: float = 1.0
var nerve_radius: float = 90.0
## The static nerve rests this long between shocks.
var nerve_cooldown: float = 1.0
## Damage taken is never cut by more than this.
var max_armour: float = 0.6
## Stat -> { "values": one per rarity, "slots": the gear slots it can roll on }.
var buffs: Dictionary = { }


static func from_dict(data: Dictionary) -> GearRules:
	var def := GearRules.new()
	DataSchema.apply(def, data)
	return def


## Rules the schema cannot express; one message per problem.
static func cross_check(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var pool: Dictionary = data.get("buffs", { })
	for stat: Variant in pool:
		if not STATS.has(stat):
			problems.append("buff '%s' is not a gear stat" % stat)
		var entry: Dictionary = pool[stat] if pool[stat] is Dictionary else { }
		var values: Variant = entry.get("values")
		if not values is Array or (values as Array).size() != TIERS:
			problems.append("buff '%s' needs %d values" % [stat, TIERS])
		for slot: Variant in entry.get("slots", []):
			if slot != IMPLANT and not PIECES.has(slot):
				problems.append("buff '%s': '%s' is not a gear slot" % [stat, slot])
	for slot: String in PIECES + [IMPLANT]:
		var able: int = pool \
				.values() \
				.filter(
			func(entry: Variant) -> bool:
				return entry is Dictionary and (entry as Dictionary).get("slots", []).has(slot),
		) \
				.size()
		# One more than it needs: a piece never rolls its own stat.
		if able <= int(data.get("buff_count", 0)):
			problems.append("too few buffs can roll on %s" % slot)
	return problems


static func is_flat(stat: String) -> bool:
	return FLAT_STATS.has(stat)


## "+8 s oxygen", "5% less damage taken".
static func stat_text(stat: String, amount: float) -> String:
	var shown: float = amount if is_flat(stat) else amount * 100.0
	return str(STATS.get(stat, stat)) % roundi(shown)


func buff_amount(stat: String, tier: int) -> float:
	var values: Array = (buffs.get(stat, { }) as Dictionary).get("values", [])
	return float(values[mini(tier, values.size() - 1)]) if not values.is_empty() else 0.0


## The buffs a copy of `item` can roll, sorted: right slot, never its own stat.
func buffs_for(item: ItemDef) -> PackedStringArray:
	var found := PackedStringArray()
	for stat: String in buffs:
		if stat != item.stat and (buffs[stat]["slots"] as Array).has(item.gear_slot):
			found.append(stat)
	found.sort()
	return found


## What a copy does, one line per effect: its own first, then its buffs.
func lines_of(slot: PodSlot, item: ItemDef) -> PackedStringArray:
	var lines := PackedStringArray([stat_text(item.stat, item.amount)])
	for stat: String in slot.buffs:
		lines.append(stat_text(stat, buff_amount(stat, item.tier)))
	return lines


## The gear slot worn place `place` takes.
static func slot_of(place: int) -> String:
	return PIECES[place] if place < PIECES.size() else IMPLANT


static func place_name(place: int) -> String:
	if place < PIECES.size():
		return PIECES[place].to_upper()
	return "IMPLANT %d" % (place - PIECES.size() + 1)
