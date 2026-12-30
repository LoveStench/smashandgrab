class_name SlotActions
extends RefCounted
## What the title screen's buttons do to a slot (Draft 31, Stage 5 step 4),
## through SaveStore. A new game is written at once; continuing a slot whose
## run flag is on settles the loss and writes it straight away, so the
## notice can't show twice; delete removes only that slot's files.


## The quest ids a new game starts with: the quests active in the data
## (whatever the current save has done).
static func starting_quests(content: LevelContent) -> PackedStringArray:
	var ids := PackedStringArray()
	var ids_sorted: Array[String] = content.quests.keys()
	ids_sorted.sort()
	for id: String in ids_sorted:
		var quest: QuestDef = content.quests[id]
		if not quest.is_active():
			continue
		ids.append(quest.id)
	return ids


## A new game in `slot`, written; null if the write failed. `force` only
## after the player confirmed replacing a damaged slot. `lessons` for the first run.
static func new_game(
	store: SaveStore,
	slot: int,
	quests: PackedStringArray,
	seed_value: int,
	force: bool = false,
	lessons: bool = false,
) -> Profile:
	var profile: Profile = Profile.new_game(slot, quests, seed_value)
	FirstRun.begin(profile, lessons)
	if not store.write(profile, force):
		return null
	return profile


## The profile in `slot` with a lost run settled and written, or null.
static func continue_slot(store: SaveStore, slot: int) -> Profile:
	var profile: Profile = store.load_profile(slot)
	if profile != null and profile.settle_lost_run():
		store.write(profile)
	return profile


static func delete(store: SaveStore, slot: int) -> void:
	store.delete(slot)
