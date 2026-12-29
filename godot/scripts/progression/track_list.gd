class_name TrackList
extends RefCounted
## The recipes and upgrades the player tracks (Draft 70), as many as they like: the
## parts it all takes added up, and which of them are still short. A thing no
## longer to be had is left out. Quests are not picked: every one you took is
## followed until it is handed in (followed). Pure.

var things: Array[Tracking] = []
## Part id -> how many everything tracked takes together.
var parts: Dictionary[String, int] = { }


static func of(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> TrackList:
	var made := TrackList.new()
	for id: String in profile.tracked:
		var thing: Tracking = Tracking.about(id, profile, catalog, content)
		if thing != null and not thing.is_quest():
			made.add(thing)
	return made


## What is tracked, and every quest that was taken.
static func followed(
	profile: Profile,
	catalog: ItemCatalog,
	content: ProgressionContent,
	stories: Dictionary[String, QuestDef],
) -> TrackList:
	var made: TrackList = of(profile, catalog, content)
	for id: String in profile.quests:
		made.add(Tracking.about(id, profile, catalog, content, stories))
	return made


func add(thing: Tracking) -> void:
	if thing == null:
		return
	things.append(thing)
	for part: String in thing.parts:
		parts[part] = int(parts.get(part, 0)) + int(thing.parts[part])


func is_empty() -> bool:
	return things.is_empty()


## Part id -> how many are missing with `stash` and what is on you.
func short_of(stash: Stash, on_you: Dictionary = { }) -> Dictionary[String, int]:
	var short: Dictionary[String, int] = { }
	for part: String in parts:
		var gap: int = parts[part] - stash.count_of(part) - int(on_you.get(part, 0))
		if gap > 0:
			short[part] = gap
	return short


## "2 of 4 for Shotgun", or "2 of 9 tracked" when more than one thing takes it:
## a part picked up, with `held` of them so far. "" for anything else.
func pickup_words(item_id: String, held: int) -> String:
	if not parts.has(item_id):
		return ""
	var wants: Array[Tracking] = things.filter(
		func(thing: Tracking) -> bool:
			return thing.parts.has(item_id),
	)
	var count: String = "%d of %d" % [mini(held, parts[item_id]), parts[item_id]]
	return count + (" for " + wants[0].title if wants.size() == 1 else " tracked")


## What can be finished soonest first.
func closest(profile: Profile) -> Array[Tracking]:
	var order: Array[Tracking] = things.duplicate()
	order.sort_custom(
		func(a: Tracking, b: Tracking) -> bool:
			return a.share(profile) > b.share(profile),
	)
	return order
