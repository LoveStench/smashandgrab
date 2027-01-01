class_name GearRules
extends RefCounted
## What gear can do (gear.json, Drafts 53 and 76): where each piece is worn, the
## lines it can have and how big each is, and how the numbers read. A piece's
## own effect (`stat`, `amount`) is on its item; every copy also carries lines
## (GearRolls), sized by their grade and the piece's rarity. A line with a
## `build` changes how you play (GearEffects); the rest are plain stats.

## Worn places in order: the four pieces, then the implant sockets.
const PIECES: Array[String] = ["helmet", "armour", "gauntlets", "boots"]
const IMPLANT := "implant"
const MAX_IMPLANTS := 4
const WORN_SLOTS := 8
## Common to epic; there is no prismatic gear.
const TIERS := 4
## A line comes in three grades.
const GRADES := 3
const BUILDS: Array[String] = ["melee", "fire", "dash"]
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
	"bits": "+%d%% bits found",
	"reach": "+%d%% slash reach",
	"cut": "+%d%% slash damage",
	"again": "Slash kills ready the next slash %d%% sooner",
	"riposte": "Bullets you cut fly back for %d",
	"drink": "Slashing three or more heals %.1f",
	"guard": "%d%% less damage taken after a slash hits",
	"light": "+%d%% chance to set creatures alight",
	"hot": "+%d%% burning damage",
	"long": "+%d%% burning time",
	"spread": "%d%% chance fire spreads when a creature dies",
	"pop": "Creatures that die burning explode for %d",
	"fuel": "+%d%% damage to burning creatures",
	"ram": "Dashing through creatures hits for %d",
	"wind": "Kills after a dash ready the next %d%% sooner",
	"slip": "+%d%% damage after a dash",
	"trail": "Dashing leaves fire that burns for %d",
	"slick": "%d%% less damage taken after a dash",
	"thump": "A dash ends in a blast for %d",
	"barrel": "Dashes throw creatures for %d",
	"charge": "Hold dash to charge for %.1f s",
}
const FLAT_STATS: Array[String] = [
	"oxygen",
	"clot",
	"heart",
	"nerve",
	"max_health",
	"riposte",
	"drink",
	"pop",
	"ram",
	"trail",
	"thump",
	"barrel",
	"charge",
]
## Flat stats counted in tenths, not whole numbers.
const TENTHS: Array[String] = ["drink", "charge"]
## Stats only a set gives: no line can.
const SET_STATS: Array[String] = ["barrel", "charge"]
const SCHEMA := {
	"buff_count": { "type": TYPE_INT, "min": 0.0, "max": 4.0 },
	"implant_slots": { "type": TYPE_INT, "min": 0.0, "max": MAX_IMPLANTS },
	"adrenal_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"nerve_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 480.0 },
	"nerve_cooldown": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"max_armour": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.9 },
	"grade_weights": { "type": TYPE_ARRAY, "min_items": GRADES },
	"rarity_scale": { "type": TYPE_ARRAY, "min_items": TIERS },
	"most_alike": { "type": TYPE_INT, "min": 1.0, "max": 24.0 },
	"reroll_bits": { "type": TYPE_ARRAY, "min_items": TIERS },
	"inherit_bits": { "type": TYPE_ARRAY, "min_items": TIERS },
	"copy_bits": { "type": TYPE_ARRAY, "min_items": TIERS },
	"set_copy_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 20.0 },
	"fabricator_from_level": { "type": TYPE_INT, "min": 0.0, "max": 100.0 },
	"builds": { "type": TYPE_DICTIONARY },
	"buffs": { "type": TYPE_DICTIONARY },
	"sets": { "type": TYPE_DICTIONARY, "optional": true },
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
## How often each grade is rolled.
var grade_weights: Array = [50, 35, 15]
## How much of an epic piece's amount each rarity gives.
var rarity_scale: Array = [0.35, 0.5, 0.75, 1.0]
## Only this many of the same line count, the best ones.
var most_alike: int = 4
## The bench's prices in bits, by the rarity of the piece worked on (Draft 88):
## a new line, a line carried over, and a copy (which costs its parts too).
var reroll_bits: Array = [30, 50, 90, 150]
var inherit_bits: Array = [80, 140, 250, 400]
var copy_bits: Array = [40, 80, 160, 300]
## A copy of a piece from a set costs this many times the bits: it takes none of the
## parts that only its hunter drops.
var set_copy_scale: float = 2.0
## The fabricator opens at this ritual level.
var fabricator_from_level: int = 3
## Build -> what wearing any line of it adds once, by stat.
var builds: Dictionary = { }
## Stat -> { "values": an epic piece's, one per grade, "slots": the gear slots it
## can roll on, "build": for a build line, which }.
var buffs: Dictionary = { }
## Set -> { "name", "bonuses": how many pieces worn (as text) -> what they add, by stat }.
var sets: Dictionary = { }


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
		if not values is Array or (values as Array).size() != GRADES:
			problems.append("buff '%s' needs %d values" % [stat, GRADES])
		if entry.has("build") and not BUILDS.has(entry["build"]):
			problems.append("buff '%s': '%s' is not a build" % [stat, entry["build"]])
		for slot: Variant in entry.get("slots", []):
			if slot != IMPLANT and not PIECES.has(slot):
				problems.append("buff '%s': '%s' is not a gear slot" % [stat, slot])
	for slot: String in PIECES + [IMPLANT]:
		# One more than it needs: a piece never rolls its own stat.
		if _able(pool, slot, false) <= int(data.get("buff_count", 0)):
			problems.append("too few buffs can roll on %s" % slot)
		if _able(pool, slot, true) == 0:
			problems.append("no build line can roll on %s" % slot)
	for build: Variant in data.get("builds", { }):
		for stat: Variant in data["builds"][build]:
			if not BUILDS.has(build) or not pool.has(stat):
				problems.append("build '%s' adds an unknown '%s'" % [build, stat])
	for key: String in ["reroll_bits", "inherit_bits", "copy_bits"]:
		var prices: Variant = data.get(key, [])
		if prices is Array and (prices as Array).any(_is_no_price):
			problems.append("%s must be numbers of 0 or more" % key)
	_check_sets(data.get("sets", { }), problems)
	return problems


static func _check_sets(all: Dictionary, problems: PackedStringArray) -> void:
	for id: Variant in all:
		var bonuses: Variant = all[id].get("bonuses") if all[id] is Dictionary else null
		if not bonuses is Dictionary or str(all[id].get("name", "")).is_empty():
			problems.append("set '%s' needs a name and bonuses" % id)
			continue
		for pieces: Variant in bonuses:
			if not str(pieces).is_valid_int() or int(pieces) < 1 or int(pieces) > PIECES.size():
				problems.append("set '%s': '%s' is not a number of pieces" % [id, pieces])
			for stat: Variant in bonuses[pieces]:
				if not STATS.has(stat):
					problems.append("set '%s' adds an unknown '%s'" % [id, stat])


static func _is_no_price(value: Variant) -> bool:
	return not (value is float or value is int) or float(value) < 0.0


## How many build lines, or stat lines, `slot` can roll.
static func _able(pool: Dictionary, slot: String, build: bool) -> int:
	var able: int = 0
	for entry: Variant in pool.values():
		if entry is Dictionary and (entry as Dictionary).has("build") == build:
			able += int((entry as Dictionary).get("slots", []).has(slot))
	return able


static func is_flat(stat: String) -> bool:
	return FLAT_STATS.has(stat)


## `amount` as the number the player reads: whole, or in tenths.
static func shown(stat: String, amount: float) -> float:
	return snappedf(amount if is_flat(stat) else amount * 100.0, _step(stat))


static func _step(stat: String) -> float:
	return 0.1 if TENTHS.has(stat) else 1.0


## "+8 s oxygen", "5% less damage taken".
static func stat_text(stat: String, amount: float) -> String:
	return str(STATS.get(stat, stat)) % shown(stat, amount)


## The build `stat` belongs to, or "" for a stat line.
func build_of(stat: String) -> String:
	return str((buffs.get(stat, { }) as Dictionary).get("build", ""))


## What wearing `worn` pieces of set `id` adds, by stat.
func set_bonus(id: String, worn: int) -> Dictionary:
	var sum: Dictionary = { }
	var bonuses: Dictionary = (sets.get(id, { }) as Dictionary).get("bonuses", { })
	for pieces: String in bonuses:
		if worn >= int(pieces):
			sum.merge(bonuses[pieces])
	return sum


## The set a piece is one of, in words: its name, then a line for each bonus. Empty for
## a piece with none.
func set_lines(item: ItemDef) -> PackedStringArray:
	var lines := PackedStringArray()
	if not sets.has(item.gear_set):
		return lines
	lines.append(str(sets[item.gear_set]["name"]))
	var bonuses: Dictionary = sets[item.gear_set]["bonuses"]
	for pieces: String in bonuses:
		for stat: String in bonuses[pieces]:
			lines.append("%s worn: %s" % [pieces, stat_text(stat, float(bonuses[pieces][stat]))])
	return lines


## What a line of `grade` gives on a piece of rarity `tier`: always what its
## words say, and never nothing.
func buff_amount(stat: String, tier: int, grade: int = GRADES - 1) -> float:
	var values: Array = (buffs.get(stat, { }) as Dictionary).get("values", [])
	if values.is_empty():
		return 0.0
	var amount: float = float(values[clampi(grade, 0, values.size() - 1)])
	amount *= float(rarity_scale[clampi(tier, 0, rarity_scale.size() - 1)])
	var read: float = maxf(shown(stat, amount), _step(stat))
	return read if is_flat(stat) else read / 100.0


## The stat lines, or the build lines, a copy of `item` can roll, sorted: right
## slot, never its own stat.
func buffs_for(item: ItemDef, build: bool = false) -> PackedStringArray:
	var found := PackedStringArray()
	for stat: String in buffs:
		if (build_of(stat) != "") != build or stat == item.stat:
			continue
		if (buffs[stat]["slots"] as Array).has(item.gear_slot):
			found.append(stat)
	found.sort()
	return found


## What a copy does, one line per effect: its own first, then its lines.
func lines_of(slot: PodSlot, item: ItemDef) -> PackedStringArray:
	var lines := PackedStringArray([stat_text(item.stat, item.amount)])
	for k: int in slot.buffs.size():
		var stat: String = slot.buffs[k]
		lines.append(stat_text(stat, buff_amount(stat, item.tier, slot.grade_of(k))))
	return lines


## The gear slot worn place `place` takes.
static func slot_of(place: int) -> String:
	return PIECES[place] if place < PIECES.size() else IMPLANT


static func place_name(place: int) -> String:
	if place < PIECES.size():
		return PIECES[place].to_upper()
	return "IMPLANT %d" % (place - PIECES.size() + 1)
