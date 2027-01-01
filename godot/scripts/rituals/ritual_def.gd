class_name RitualDef
extends RefCounted
## The rituals' numbers from data/rituals.json (DESIGN §5, Draft 59): what the
## small hulks roll at each ritual level, what each Major ritual costs and
## guarantees, the Deepenings after them, Minor rituals, and how monster parts
## drop. Level 0 is a new save; each Major or Deepening goes up one, for good.

const SCHEMA := {
	"levels": { "type": TYPE_ARRAY, "min_items": 2 },
	"deepenings": { "type": TYPE_ARRAY, "min_items": 1 },
	"minor_cost": { "type": TYPE_INT, "min": 1.0, "max": 5.0 },
	"hunt_cost": { "type": TYPE_INT, "min": 1.0, "max": 5.0 },
	"minor_tilt": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"quests_for_minor": { "type": TYPE_INT, "min": 0.0, "max": 5.0 },
	"quests_for_major": { "type": TYPE_INT, "min": 0.0, "max": 5.0 },
	"quests_for_deepening": { "type": TYPE_INT, "min": 0.0, "max": 5.0 },
	"heart": { "type": TYPE_STRING },
	"strains": { "type": TYPE_DICTIONARY },
	"steer_weight": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"strain_home": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"part_chance": { "type": TYPE_DICTIONARY },
	"part_weights": { "type": TYPE_DICTIONARY },
	"heart_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"pity": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
}
const LEVEL_SCHEMA := {
	"odds": { "type": TYPE_DICTIONARY },
	"guarantee": { "type": TYPE_STRING, "optional": true },
	"rarity": { "type": TYPE_STRING, "values": Rarity.NAMES, "optional": true },
	"cost": { "type": TYPE_INT, "min": 1.0, "max": 5.0, "optional": true },
}
const DEEPENING_SCHEMA := {
	"name": { "type": TYPE_STRING },
	"cost": { "type": TYPE_INT, "min": 1.0, "max": 5.0 },
	"text": { "type": TYPE_STRING },
	"reward": { "type": TYPE_STRING },
	"changes": { "type": TYPE_DICTIONARY },
}
## The NPC whose quests open the altar.
const KEEPER := "mother_umbra"

## Per level: `odds` (difficulty id -> weight, easiest first) and, past level
## 0, the Major ritual that reaches it.
var levels: Array = []
var deepenings: Array = []
var minor_cost: int = 4
## Black hearts that a Minor ritual for the Scorpion takes.
var hunt_cost: int = 2
## Calmer divides, and Nastier multiplies, the odds by this at each step up.
var minor_tilt: float = 2.0
var quests_for_minor: int = 1
var quests_for_major: int = 3
var quests_for_deepening: int = 5
var heart: String = "black_heart"
## Part strain -> the biome it pulls a summoned hulk towards.
var strains: Dictionary = { }
var steer_weight: float = 2.0
## How often a part is of the strain of the biome it dropped in.
var strain_home: float = 0.7
## Creature id (or "elite") -> chance a kill drops a part.
var part_chance: Dictionary = { }
var part_weights: Dictionary = { }
## Share of parts that are hearts, where hearts drop.
var heart_chance: float = 0.2
## Added to the odds of what you need, per extraction without it.
var pity: float = 0.35


static func from_dict(data: Dictionary) -> RitualDef:
	var def := RitualDef.new()
	DataSchema.apply(def, data)
	return def


## The level the last Major reaches; the Deepenings go on from there.
func last_major() -> int:
	return levels.size() - 1


func max_level() -> int:
	return last_major() + deepenings.size()


## What a small hulk rolls at `level` (difficulty id -> weight). The
## Deepenings keep the last Major's.
func odds_at(level: int) -> Dictionary:
	if levels.is_empty():
		return { }
	return levels[clampi(level, 0, last_major())]["odds"]


func is_deep(level: int) -> bool:
	return level > last_major()


## The Deepening that reached `level`, or {} if none did.
func deepening_at(level: int) -> Dictionary:
	var k: int = level - last_major() - 1
	return deepenings[k] if k >= 0 and k < deepenings.size() else { }


## The Major ritual (not Deepening) that reaches `level`.
func major_at(level: int) -> Dictionary:
	return levels[level] if level > 0 and level <= last_major() else { }


## Parts or hearts the ritual reaching `level` takes (0 past the last).
func cost_at(level: int) -> int:
	var ritual: Dictionary = deepening_at(level) if is_deep(level) else major_at(level)
	return int(ritual.get("cost", 0))


## The difficulty the ritual reaching `level` guarantees.
func guarantee_at(level: int) -> String:
	return str(levels[clampi(level, 1, last_major())].get("guarantee", ""))


## "RITUAL LEVEL 2", "THE THIRD DEEPENING".
func title(level: int) -> String:
	if is_deep(level):
		return "THE " + str(deepening_at(level).get("name", "")).to_upper()
	return "RITUAL LEVEL %d" % level


## Problems one file can show; `difficulties` are the ids there are, easiest
## first, and `biomes` the biome ids.
static func cross_check(
	data: Dictionary,
	difficulties: PackedStringArray,
	biomes: PackedStringArray,
) -> PackedStringArray:
	var problems := PackedStringArray()
	for k: int in (data.get("levels", []) as Array).size():
		var level: Variant = data["levels"][k]
		if not level is Dictionary:
			problems.append("level %d must be an object" % k)
			continue
		for problem: String in DataSchema.validate(level, LEVEL_SCHEMA):
			problems.append("level %d: %s" % [k, problem])
		_check_level(k, level, difficulties, problems)
	for deepening: Variant in data.get("deepenings", []):
		if not deepening is Dictionary:
			problems.append("a deepening must be an object")
			continue
		var where: String = "deepening '%s'" % deepening.get("name", "")
		for problem: String in DataSchema.validate(deepening, DEEPENING_SCHEMA):
			problems.append("%s: %s" % [where, problem])
		_check_changes(deepening.get("changes", { }), where, difficulties, problems)
	for strain: Variant in data.get("strains", { }):
		if not biomes.has(str(data["strains"][strain])):
			problems.append("strain '%s' pulls towards an unknown biome" % strain)
	for rarity: Variant in data.get("part_weights", { }):
		if Rarity.index(str(rarity)) < 0:
			problems.append("part_weights: unknown rarity '%s'" % rarity)
	return problems


static func _check_level(
	k: int,
	level: Dictionary,
	difficulties: PackedStringArray,
	problems: PackedStringArray,
) -> void:
	var odds: Dictionary = level.get("odds", { }) if level.get("odds") is Dictionary else { }
	if odds.size() < 2:
		problems.append("level %d: odds need at least two difficulties" % k)
	var last: int = -1
	for id: Variant in odds:
		var at: int = difficulties.find(str(id))
		if at < 0:
			problems.append("level %d: '%s' is not a difficulty" % [k, id])
		elif at < last:
			problems.append("level %d: odds must go from the easiest up" % k)
		last = at
		if float(odds[id]) <= 0.0:
			problems.append("level %d: odds for '%s' must be above 0" % [k, id])
	if k == 0:
		return
	for field: String in ["guarantee", "rarity", "cost"]:
		if not level.has(field):
			problems.append("level %d needs '%s'" % [k, field])
	if level.has("guarantee") and not odds.has(level["guarantee"]):
		problems.append("level %d guarantees a difficulty it does not offer" % k)


## Each change must name a real difficulty and pass that field's own rule.
static func _check_changes(
	changes: Variant,
	where: String,
	difficulties: PackedStringArray,
	problems: PackedStringArray,
) -> void:
	if not changes is Dictionary:
		return
	for id: Variant in changes:
		if not difficulties.has(str(id)):
			problems.append("%s: '%s' is not a difficulty" % [where, id])
			continue
		for field: Variant in changes[id]:
			if not DifficultyDef.SCHEMA.has(field):
				problems.append("%s: '%s' is not a difficulty field" % [where, field])
				continue
			var one: Dictionary = { field: changes[id][field] }
			var rule: Dictionary = { field: DifficultyDef.SCHEMA[field] }
			for problem: String in DataSchema.validate(one, rule):
				problems.append("%s: %s" % [where, problem])


## Problems against the items: every strain has a part of each rarity, the
## heart exists, and each reward is a ritual-only item with a blueprint.
func check(catalog: ItemCatalog) -> PackedStringArray:
	var problems := PackedStringArray()
	for strain: String in strains:
		for tier: int in Rarity.NAMES.size():
			if catalog.part_of(strain, tier).is_empty():
				problems.append(
					"rituals.json: no %s part of strain '%s'" % [Rarity.NAMES[tier], strain]
				)
	var heart_item: ItemDef = catalog.item(heart)
	if heart_item == null or heart_item.kind != "monster_part":
		problems.append("rituals.json: heart '%s' is not a monster part" % heart)
	var given: Dictionary[String, bool] = { }
	for deepening: Dictionary in deepenings:
		var id: String = str(deepening.get("reward", ""))
		var item: ItemDef = catalog.item(id)
		if item == null or not item.ritual_only or item.blueprint.is_empty():
			problems.append(
				"rituals.json: reward '%s' must be a ritual-only item with a blueprint" % id
			)
		given[id] = true
	for item: ItemDef in catalog.items.values():
		if item.ritual_only and item.is_craftable_kind() and not given.has(item.id):
			problems.append("items/%s.json: ritual only, but no Deepening gives it" % item.id)
	return problems
