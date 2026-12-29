class_name SlotSummary
extends RefCounted
## What a title-screen slot card shows (Draft 31, Stage 5 step 4): the slot's
## state, its card rows, the buttons it offers, and the texts for the delete
## confirm and the "Last run lost" notice. Pure: reads through SaveStore,
## never writes.

enum Action {
	NEW_GAME,
	CONTINUE,
	DELETE,
	NEW_GAME_HERE,
}

var slot: int = 0
var state: SaveStore.State = SaveStore.State.EMPTY
## The slot's profile (OK slots only).
var profile: Profile
## Card rows: [label, value] pairs.
var rows: Array[PackedStringArray] = []
## The run flag was still on: the run was lost when the game closed.
var lost_run: bool = false
var actions: Array[Action] = []


## Reads `slot`. `now` is a datetime string ("YYYY-MM-DDTHH:MM:SS") for
## "today" in the last-played row.
static func read(
	store: SaveStore,
	slot_number: int,
	catalog: ItemCatalog,
	stash_capacity: int,
	now: String,
) -> SlotSummary:
	var summary := SlotSummary.new()
	summary.slot = slot_number
	summary.profile = store.load_profile(slot_number)
	summary.state = SaveStore.State.OK if summary.profile != null else store.state(slot_number)
	match summary.state:
		SaveStore.State.EMPTY:
			summary.actions = [Action.NEW_GAME]
		SaveStore.State.DAMAGED:
			summary.actions = [Action.NEW_GAME_HERE, Action.DELETE]
		SaveStore.State.OK:
			summary.actions = [Action.CONTINUE, Action.DELETE]
			summary.lost_run = summary.profile.run_in_progress
			summary.rows = card_rows(summary.profile, catalog, stash_capacity, now)
	return summary


static func card_rows(
	p: Profile,
	catalog: ItemCatalog,
	stash_capacity: int,
	now: String,
) -> Array[PackedStringArray]:
	return [
		PackedStringArray(["Bit pool", thousands(p.bit_pool.bits)]),
		PackedStringArray(["Stash", "%d / %d" % [p.stash.used(), stash_capacity]]),
		PackedStringArray(["Gun", gun_text(p, catalog)]),
		PackedStringArray(["Runs", "%d · home %d" % [p.runs, p.extracted]]),
		PackedStringArray(["Last played", last_played(p.saved_at, now)]),
	]


## What the small card on the title has room for: bits, runs, when; "" with no
## profile.
func card_text() -> String:
	if profile == null:
		return ""
	var played: String = rows[-1][1]
	var runs: String = "%d runs, home %d" % [profile.runs, profile.extracted]
	return "%s bits\n%s\n%s" % [thousands(profile.bit_pool.bits), runs, played]


## Your guns' names in capitals, or "freebie kit" with none.
static func gun_text(p: Profile, catalog: ItemCatalog) -> String:
	var names := PackedStringArray()
	for gun: PodSlot in p.guns:
		if gun != null:
			names.append(item_name(gun.item_id, catalog))
	return "freebie kit" if names.is_empty() else " and ".join(names)


static func item_name(id: String, catalog: ItemCatalog) -> String:
	var item: ItemDef = catalog.item(id) if catalog != null else null
	return (item.name if item != null else id).to_upper()


## The delete confirm's line: "1,240 bits, 34 stash slots and your RIFLE."
func delete_text(catalog: ItemCatalog) -> String:
	if profile == null:
		return "The damaged save and its backup are removed."
	var parts := PackedStringArray()
	parts.append("%s bits" % thousands(profile.bit_pool.bits))
	var used: int = profile.stash.used()
	parts.append("%d stash slot%s" % [used, "" if used == 1 else "s"])
	if profile.guns[0] != null:
		parts.append("your %s" % gun_text(profile, catalog))
	var last: String = parts[parts.size() - 1]
	parts.remove_at(parts.size() - 1)
	return "%s and %s." % [", ".join(parts), last]


## The "Last run lost" notice: what went, from the run section.
static func lost_notice(p: Profile, catalog: ItemCatalog) -> String:
	if p.run_guns.is_empty():
		return "The game closed during a raid. What you carried is gone."
	if p.run_freebie:
		return "The game closed during a raid. The freebie kit and what you carried are gone."
	var names := PackedStringArray()
	for id: String in p.run_guns:
		names.append(item_name(id, catalog))
	var gear: String = ", your gear" if p.run_gear > 0 else ""
	return "The game closed during a raid. Your %s%s and your supplies are gone." % [
		" and ".join(names),
		gear,
	]


## "today 20:14" on the same day as `now`, else the date; "" if unknown.
static func last_played(saved_at: String, now: String) -> String:
	if saved_at.length() < 16:
		return ""
	if now.length() >= 10 and saved_at.substr(0, 10) == now.substr(0, 10):
		return "today %s" % saved_at.substr(11, 5)
	return saved_at.substr(0, 10)


## 1240 -> "1,240".
static func thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out
