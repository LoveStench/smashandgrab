class_name HulkReadout
extends RefCounted
## The text of a hulk's readout in the cannon (DESIGN §2, Drafts 43-44):
## name, biomes, size, difficulty and best loot, with a quest marker instead
## of quest text. The event hulk also says how long it stays. Pure.

## How a line the Spacers have not sold you ends.
const LOCKED := "ask the Spacers"


## The four lines the Spacers' upgrades fill in (Draft 51), top to bottom.
## The level is only built at the launch, so nests and loot are what a hulk
## like this has, not a count.
static func scan_lines(
	hulk: HulkDef,
	content: LevelContent,
	upgrades: Upgrades,
	numbers: ProgressionDef,
) -> PackedStringArray:
	var nests: int = 0
	if content.gen != null:
		var rooms: int = roundi(hulk.width_slots * hulk.height_slots * content.gen.fill)
		nests = content.gen.nests_for(hulk.danger, rooms)
	return PackedStringArray(
		[
			_scan("Enemy types", ", ".join(enemy_kinds(hulk)), upgrades.has("readout_enemies")),
			_scan("Elites", elites(hulk), upgrades.has("readout_elites")),
			_scan("Buff nests", "about %d" % nests, upgrades.has("readout_nests")),
			_scan(
				"Estimated loot",
				loot_range(hulk, content, numbers),
				upgrades.has("readout_loot"),
			),
		]
	)


static func _scan(title: String, value: String, owned: bool) -> String:
	return "%s: %s" % [title, value if owned else LOCKED]


## Every creature this difficulty sends or keeps asleep, as plurals.
static func enemy_kinds(hulk: HulkDef) -> PackedStringArray:
	var def: DifficultyDef = hulk.difficulty
	var kinds := PackedStringArray()
	for id: String in def.arrivals.keys() + def.tough_arrivals.keys() + def.sleeper_kinds:
		if not kinds.has(id + "s"):
			kinds.append(id + "s")
	return kinds


static func elites(hulk: HulkDef) -> String:
	if hulk.difficulty.elite_share <= 0.0:
		return "none"
	return "about 1 in %d" % roundi(1.0 / hulk.difficulty.elite_share)


## "660-1,220": what a full sweep is worth, rounded to tens.
static func loot_range(hulk: HulkDef, content: LevelContent, numbers: ProgressionDef) -> String:
	var fill: float = content.gen.fill if content.gen != null else 1.0
	var rooms: float = hulk.width_slots * hulk.height_slots * fill
	var worth: float = rooms * numbers.loot_per_room * (1.0 + hulk.difficulty.loot_bonus / 100.0)
	return "%s-%s" % [
		MothershipScreen.group(roundi(worth * (1.0 - numbers.loot_spread) / 10.0) * 10),
		MothershipScreen.group(roundi(worth * (1.0 + numbers.loot_spread) / 10.0) * 10),
	]


## "Loot up to RARE": the hulk's best, or the best there is while no item is
## prismatic.
static func best_loot(hulk: HulkDef) -> String:
	var tier: int = mini(hulk.difficulty.top_tier(), Session.catalog().best_tier())
	return "Loot up to " + Rarity.NAMES[tier].to_upper()


## True if an accepted quest's room is placed in this hulk.
static func has_quest(hulk: HulkDef, content: LevelContent) -> bool:
	for quest: QuestDef in content.active_quests():
		if hulk.holds_quest(quest.biome):
			return true
	return false


## The readout's lines under the name.
static func lines(
	hulk: HulkDef,
	content: LevelContent,
	event_seconds_left: int,
) -> PackedStringArray:
	var out := PackedStringArray()
	out.append(", ".join(biome_names(hulk, content)))
	var size: String = "%d x %d rooms" % [hulk.width_slots, hulk.height_slots]
	if hulk.is_event:
		size += " · EVENT, leaves in %s" % clock(event_seconds_left)
	out.append(size)
	var pest: InfestationDef = content.infestations.kinds.get(hulk.infestation)
	var full: String = ", full of %s" % pest.name.to_lower() if pest != null else ""
	out.append("Difficulty: " + hulk.difficulty.name + full)
	if hulk.called_by == HulkSummon.HUNTED:
		out.append("You are hunted here, for one launch")
	elif not hulk.called_by.is_empty():
		out.append("Called by a %s ritual" % hulk.called_by.capitalize())
	var prize: PrizeDef = content.prizes.prizes.get(hulk.prize)
	if prize != null:
		out.append("Prize: %s" % prize.name)
	out.append(best_loot(hulk))
	if hulk.for_gear:
		out.append("No bounties here")
	return out


## What its prize does and what it is infested with, in words. The launch bay
## only names hulks, so this is where a player learns it (Draft 69).
static func tips(hulk: HulkDef, content: LevelContent) -> PackedStringArray:
	var out := PackedStringArray()
	var prize: PrizeDef = content.prizes.prizes.get(hulk.prize)
	if prize != null:
		out.append("%s: %s" % [prize.name, prize.tip])
	var pest: InfestationDef = content.infestations.kinds.get(hulk.infestation)
	if pest != null:
		out.append("%s: %s Loot x%s." % [pest.name, pest.tip, String.num(pest.pay)])
	return out


static func biome_names(hulk: HulkDef, content: LevelContent) -> PackedStringArray:
	var names := PackedStringArray()
	for id: String in hulk.biomes:
		var biome: BiomeDef = content.biomes.get(id)
		names.append(biome.name if biome != null else id)
	return names


## 4325 -> "1:12:05"; 1421 -> "23:41"; negative counts as 0.
static func clock(seconds: int) -> String:
	var s: int = maxi(seconds, 0)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]
