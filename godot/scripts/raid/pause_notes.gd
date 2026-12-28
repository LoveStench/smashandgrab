class_name PauseNotes
extends RefCounted
## What the pause menu says next to its buttons (Draft 67): what you track and
## how far this raid has got it, the quests this hulk can move on and the ones
## it can't, and what you carry. Words only; pure.

const NOTHING_TRACKED := "Nothing. Press TRACK on a recipe or an upgrade at home."
const ENOUGH := "Get out alive and you can build it."

## What is tracked, "" for nothing.
var title: String = ""
## [part, "38 at home, 6 on you", "needs 4"] for each part.
var parts: Array[PackedStringArray] = []
## Every part is at home or on you.
var enough: bool = false
## [quest, how far] for this hulk, and for others.
var here: Array[PackedStringArray] = []
var elsewhere: Array[PackedStringArray] = []
var bits: int = 0
var things: int = 0


static func of(
	tracked: Tracking,
	profile: Profile,
	haul: RaidHaul,
	catalog: ItemCatalog,
	story: Array[QuestDef],
	tracker: QuestTracker,
) -> PauseNotes:
	var made := PauseNotes.new()
	made.bits = haul.bits
	made.things = haul.item_count()
	if tracked != null:
		made._add_parts(tracked, profile, haul, catalog)
	for quest: QuestDef in story:
		if profile.stash.count_of(quest.item) == 0:
			var found: bool = haul.items.get(quest.item, 0) > 0
			var way: String = "You have it. Get out alive." if found else "not found yet"
			var where: String = quest.room.left(1).to_upper() + quest.room.substr(1) if not quest \
					.room \
					.is_empty() else "Quest room"
			var line: String = way if found else "%s, %s." % [where, way]
			made.here.append(PackedStringArray([quest.name, line]))
	if tracker != null:
		made.here.append_array(_lines(tracker, true))
		made.elsewhere = _lines(tracker, false)
	return made


func _add_parts(tracked: Tracking, profile: Profile, haul: RaidHaul, catalog: ItemCatalog) -> void:
	title = tracked.title
	enough = true
	for part: String in tracked.parts:
		var home: int = profile.stash.count_of(part)
		var on_you: int = haul.items.get(part, 0)
		var wanted: int = int(tracked.parts[part])
		enough = enough and home + on_you >= wanted
		var has := PackedStringArray()
		if home > 0:
			has.append("%d at home" % home)
		if on_you > 0:
			has.append("%d on you" % on_you)
		var held: String = ", ".join(has) if not has.is_empty() else "none"
		parts.append(PackedStringArray([catalog.item(part).name, held, "needs %d" % wanted]))


static func _lines(tracker: QuestTracker, on_hulk: bool) -> Array[PackedStringArray]:
	var lines: Array[PackedStringArray] = []
	for quest: SideQuestDef in tracker.quests(on_hulk):
		var so_far: String = "%s: %d of %d." % [
			quest.text,
			tracker.progress_of(quest),
			quest.objective.count,
		]
		lines.append(PackedStringArray([quest.name, so_far]))
	return lines
