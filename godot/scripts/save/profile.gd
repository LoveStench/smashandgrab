class_name Profile
extends RefCounted
## Everything one save slot remembers (DESIGN §10, Stage 5 plan D1): items
## (stash, loadout, reward claims) and unlocks are separate sections that
## never mix; the bit pool is currency, apart from both. Also quest states,
## run stats, the run-in-progress flag and the hulk offer (its seed, the
## latest windows seen and the hulks rituals called, so a reload shows the same
## hulks and a clock moved back never brings an old offer back) and the ritual
## level. Scene-free and file-free: the
## codec turns it into a dictionary and SaveStore puts that on disk.

## No slot: a dev or test session that is never written.
const NO_SLOT := 0

var slot: int = NO_SLOT
var stash := Stash.new()
var bit_pool := BitPool.new()
## The guns equipped in the two loadout slots, null where empty (Draft 29 D5:
## they go home to these slots on extraction, outside the pod and stash
## limits). The second only holds one while the first does.
var guns: Array[PodSlot] = [null, null]
## Gear worn (Draft 53), by GearRules place: helmet, armour, gauntlets, boots,
## then the implants. Goes out and comes home with the guns.
var gear: Array[PodSlot] = bare()
## The pieces kept in the fabricator (Draft 88), a bay for each worn place. They
## never go on a raid and take no stash room.
var rack: Array[PodSlot] = bare()
## Quest rewards waiting for stash room, oldest first.
var claims: Array[PodSlot] = []
## Permanent unlocks (Stage 8): the ids of upgrades bought, and learned
## blueprints as "learned:<id>" (BenchRules). Never item ids: the codec
## refuses a mix.
var unlocks: Dictionary[String, int] = { }
## Quest id -> "available", "active" (accepted) or "done".
## Side and radiant quests share it (SideQuestRules).
var quests: Dictionary[String, String] = { }
## Side or radiant quest id -> how much of its objective is met.
var quest_progress: Dictionary[String, int] = { }
## NPC id -> radiant quests handed in; the next one is rolled from it.
var radiant_done: Dictionary[String, int] = { }
## Set in the launch write (S2), cleared by the result write (S3, at pod
## LAUNCH or on a death). Found set on load = the run was lost at close.
var run_in_progress: bool = false
## The run section (Draft 31): the guns that went out with the run in
## progress and whether it was the freebie, so "Last run lost" can name it.
## Set with the flag at S2, cleared with it at S3. Not an item: the guns left
## the items at launch.
var run_guns := PackedStringArray()
var run_freebie: bool = false
## How many pieces of gear went out with it.
var run_gear: int = 0
## The supplies bought for your last launch in your own gear, or null (LastKit).
var last_kit: LastKit
var runs: int = 0
var extracted: int = 0
var died: int = 0
var lost_at_close: int = 0
var next_uid: int = 1
var offer_seed: int = 0
## Launches made (each builds a new part of its hulk, Draft 45).
var launches: int = 0
## The latest small and event windows seen (HulkOffer.window).
var offer_window: int = 0
var event_window: int = 0
## The ritual level the event hulk arrived at.
var event_level: int = 0
## Rituals (Draft 59). The level is an unlock: it only goes up and nothing
## takes it away. `summons` are the hulks rituals called, by small hulk (null
## for one the clock rolled), until the small window ends.
var ritual_level: int = 0
var rituals_done: int = 0
var summons: Array[HulkSummon] = [null, null, null]
## Extractions since the last part the next ritual needs (its rising chance).
var part_misses: int = 0
## NPC id -> the ritual level their radiant quest was accepted at.
var radiant_level: Dictionary[String, int] = { }
## The shops' stock (ShopRules, Draft 60): the latest window seen, and NPC id ->
## the item id in each changing lot ("" once sold).
var shop_window: int = 0
var shop_lots: Dictionary[String, Array] = { }
## What the player tracks (TrackList), oldest first: ids of craftable items
## and upgrade nodes. Quests are followed on their own.
var tracked: Array[String] = []
## The hulk launched at last, by its own seed (HulkDef.level_seed on offer), so
## the mothership can point at it again. 0 for none.
var last_hulk: int = 0
## The first run (FirstRun, Draft 94): whether its lessons still show, and the ids
## of the ones seen. Only a new game from the title turns them on.
var lessons_on: bool = false
var lessons: Array[String] = []
## Mother Umbra has come aboard (Arrivals). A new game from the title starts
## without her.
var umbra_here: bool = true
## The first round of bounties (Arrivals, Draft 95): whether it is on, who has come
## aboard in it, and how many times you had come home when the last one did.
var crew_round: bool = false
var crew: Array[String] = []
var crew_home: int = 0
## Place -> how many times you had come home when you last went in, or were last told
## about it (Reminders).
var tended: Dictionary[String, int] = { }
## The debug panel (F9) has changed this save: its runs say nothing about balance.
var debug: bool = false
var saved_at: String = ""


## A new game in `slot_number` (Draft 29 D10): an empty stash, 0 bits, no
## gun of its own (the freebie kit is always there), the data-active quests
## available (accepted on CREW, owner feedback 2026-12-11).
static func new_game(slot_number: int, quest_ids: PackedStringArray, seed_value: int) -> Profile:
	var profile := Profile.new()
	profile.slot = slot_number
	for id: String in quest_ids:
		profile.quests[id] = "available"
	profile.offer_seed = seed_value
	return profile


## Nothing worn.
static func bare() -> Array[PodSlot]:
	var none: Array[PodSlot] = []
	none.resize(GearRules.WORN_SLOTS)
	return none


func clear_summons() -> void:
	summons = [null, null, null]


## The clock moved on: only a hulk held for a bounty stays (RitualMission).
func send_summons_away() -> void:
	for k: int in summons.size():
		if summons[k] != null and not summons[k].held:
			summons[k] = null


## A fresh slot id for a stash, loadout or claim stack.
func take_uid() -> int:
	next_uid += 1
	return next_uid - 1


## Gives every stack in the loadout, claims and stash its own uid: the first
## holder of a shared one keeps it, the rest get fresh ones. A haul arrives
## numbered from 0, and saves from before 2026-12-12 hold shared uids.
func separate_uids() -> void:
	var all: Array[PodSlot] = []
	for gun: PodSlot in guns:
		if gun != null:
			all.append(gun)
		if gun != null and gun.off_hand != null:
			all.append(gun.off_hand)
	for piece: PodSlot in gear + rack:
		if piece != null:
			all.append(piece)
	all.append_array(claims)
	all.append_array(stash.slots)
	for held: PodSlot in all:
		next_uid = maxi(next_uid, held.uid + 1)
	var seen: Dictionary[int, bool] = { }
	for held: PodSlot in all:
		if seen.has(held.uid):
			held.uid = take_uid()
		seen[held.uid] = true


## On load: a run still flagged was lost when the game closed (§10). The
## loadout already left at launch, so this only clears the flag and counts
## it. Returns true if a run was lost (the title shows "Last run lost").
func settle_lost_run() -> bool:
	if not run_in_progress:
		return false
	run_in_progress = false
	run_guns.clear()
	run_freebie = false
	run_gear = 0
	lost_at_close += 1
	died += 1
	return true
