class_name HulkReadout
extends RefCounted
## The text of a hulk's readout in the cannon (DESIGN §2, Drafts 43-44):
## name, biomes, size, difficulty and best loot, with a quest marker instead
## of quest text. The event hulk also says how long it stays. Pure.


## "Loot up to RARE".
static func best_loot(hulk: HulkDef) -> String:
	return "Loot up to " + hulk.difficulty.top_rarity.to_upper()


## True if an accepted quest's room is placed in this hulk.
static func has_quest(hulk: HulkDef, content: LevelContent) -> bool:
	for quest: QuestDef in content.active_quests():
		if hulk.has_biome(quest.biome):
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
	out.append("Difficulty: " + hulk.difficulty.name)
	out.append(best_loot(hulk))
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
