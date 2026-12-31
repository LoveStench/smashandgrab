class_name SaveCodec
extends RefCounted
## Profile to and from the save dictionary (Stage 5 plan D1, Draft 29): an
## integer `version` with a step-by-step upgrade chain (an older save is
## upgraded once on load; a save from a newer build is refused, never
## guessed at). Items and unlocks are separate sections: an item id among the
## unlocks, or an unknown id among the items, fails the decode. No file access.

const VERSION := 8
## The two weapon slots in the loadout section.
const LOADOUT_KEYS: Array[String] = ["primary", "secondary"]
## Worn gear, and the fabricator's bays, by GearRules place.
const GEAR_KEYS: Array[String] = [
	"helmet",
	"armour",
	"gauntlets",
	"boots",
	"implant_1",
	"implant_2",
	"implant_3",
	"implant_4",
]
const QUEST_STATES: Array[String] = ["available", "active", "done"]

## Why the last decode failed ("" after a good one).
var error: String = ""
## True if the last decode refused a save from a newer build.
var too_new: bool = false

var _catalog: ItemCatalog


## `catalog` checks item ids (null skips the check: tests of the format only).
func _init(catalog: ItemCatalog = null) -> void:
	_catalog = catalog


static func encode(profile: Profile) -> Dictionary:
	var stash: Array = []
	for slot: PodSlot in profile.stash.slots:
		stash.append(_slot_out(slot))
	var claims: Array = []
	for slot: PodSlot in profile.claims:
		claims.append(_slot_out(slot))
	var loadout: Dictionary = { }
	for k: int in LOADOUT_KEYS.size():
		if profile.guns[k] != null:
			loadout[LOADOUT_KEYS[k]] = _slot_out(profile.guns[k])
	for k: int in GEAR_KEYS.size():
		if profile.gear[k] != null:
			loadout[GEAR_KEYS[k]] = _slot_out(profile.gear[k])
	var rack: Dictionary = { }
	for k: int in GEAR_KEYS.size():
		if profile.rack[k] != null:
			rack[GEAR_KEYS[k]] = _slot_out(profile.rack[k])
	return {
		"version": VERSION,
		"slot": profile.slot,
		"saved_at": profile.saved_at,
		"run_in_progress": profile.run_in_progress,
		"run": {
			"guns": Array(profile.run_guns),
			"freebie": profile.run_freebie,
			"gear": profile.run_gear,
		},
		"items": { "stash": stash, "loadout": loadout, "claims": claims, "rack": rack },
		"last_kit": profile.last_kit.to_dict() if profile.last_kit != null else null,
		"bit_pool": profile.bit_pool.bits,
		"unlocks": profile.unlocks.duplicate(),
		"quests": profile.quests.duplicate(),
		"quest_progress": profile.quest_progress.duplicate(),
		"radiant_done": profile.radiant_done.duplicate(),
		"stats": {
			"runs": profile.runs,
			"extracted": profile.extracted,
			"died": profile.died,
			"lost_at_close": profile.lost_at_close,
		},
		"next_uid": profile.next_uid,
		"offer": {
			"seed": profile.offer_seed,
			"launches": profile.launches,
			"window": profile.offer_window,
			"event_window": profile.event_window,
			"event_level": profile.event_level,
			"summons": _summons_out(profile),
		},
		"rituals": {
			"level": profile.ritual_level,
			"done": profile.rituals_done,
			"part_misses": profile.part_misses,
		},
		"radiant_level": profile.radiant_level.duplicate(),
		"tracked": profile.tracked,
		"last_hulk": profile.last_hulk,
		"debug": profile.debug,
		"first_run": {
			"on": profile.lessons_on,
			"seen": profile.lessons.duplicate(),
			"umbra_here": profile.umbra_here,
			"round": profile.crew_round,
			"crew": profile.crew.duplicate(),
			"crew_home": profile.crew_home,
			"tended": profile.tended.duplicate(),
		},
		"shops": { "window": profile.shop_window, "lots": profile.shop_lots.duplicate(true) },
	}


## The profile in `data`, or null (see `error` and `too_new`).
func decode(data: Dictionary) -> Profile:
	error = ""
	too_new = false
	var upgraded: Dictionary = upgrade(data)
	if upgraded.is_empty():
		return null
	var profile := Profile.new()
	if not _read_items(upgraded.get("items"), profile):
		return null
	if not _read_unlocks(upgraded.get("unlocks", { }), profile):
		return null
	if not _read_quests(upgraded.get("quests", { }), profile):
		return null
	if not _read_counts(
		upgraded.get("quest_progress", { }),
		profile.quest_progress,
		"quest_progress",
	):
		return null
	if not _read_counts(upgraded.get("radiant_done", { }), profile.radiant_done, "radiant_done"):
		return null
	if not _read_counts(upgraded.get("radiant_level", { }), profile.radiant_level, "radiant_level"):
		return null
	_read_plain(upgraded, profile)
	_read_first_run(upgraded, profile)
	_fresh_lines(profile)
	_read_rituals(upgraded, profile)
	_read_shops(upgraded, profile)
	profile.last_kit = LastKit.from_dict(upgraded.get("last_kit"))
	profile.separate_uids()
	return profile


## `data` brought up to VERSION, one step at a time, or {} (refused).
func upgrade(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("version", 0))
	if version > VERSION:
		too_new = true
		error = "save is from a newer build (version %d, this build reads %d)" % [version, VERSION]
		return { }
	var out: Dictionary = data.duplicate(true)
	while version < VERSION:
		out = _upgrade_step(version, out)
		version += 1
		out["version"] = version
	return out


## Version 0 (the Stage 3b session format, never written to disk but used as
## the chain's first fixture): bits and the stash at the top level. Version 1
## (to Stage 7d) only lacks the quest counts of version 2, which start empty.
## Version 2 (Stage 8) has no gear, which is simply none worn, and version 3
## (Stage 9) no mods or pairs. Version 4 (Stage 10) has rerolls and no rituals:
## it starts at ritual level 0. Version 5 (Stage 11) has no shops, which stock
## themselves the first time they are looked at. Version 6 (Stage 12) has no
## fabricator: its rack is empty. Version 7 (to Draft 93) has no first run: it is
## over, and Mother Umbra is aboard.
static func _upgrade_step(from_version: int, data: Dictionary) -> Dictionary:
	if from_version == 0:
		data["items"] = { "stash": data.get("stash", []), "loadout": { }, "claims": [] }
		data["bit_pool"] = data.get("bits", 0)
		data.erase("stash")
		data.erase("bits")
	elif from_version == 1:
		data["quest_progress"] = { }
		data["radiant_done"] = { }
	return data


func _read_first_run(data: Dictionary, profile: Profile) -> void:
	var held: Dictionary = data["first_run"] if data.get("first_run") is Dictionary else { }
	profile.lessons_on = bool(held.get("on", false))
	profile.umbra_here = bool(held.get("umbra_here", true))
	for id: Variant in held.get("seen", []) if held.get("seen") is Array else []:
		profile.lessons.append(str(id))
	profile.crew_round = bool(held.get("round", false))
	profile.crew_home = int(held.get("crew_home", 0))
	var tended: Dictionary = held["tended"] if held.get("tended") is Dictionary else { }
	for place: Variant in tended:
		profile.tended[str(place)] = int(tended[place])
	for npc: Variant in held.get("crew", []) if held.get("crew") is Array else []:
		profile.crew.append(str(npc))


func _read_items(items: Variant, profile: Profile) -> bool:
	if not items is Dictionary:
		return _fail("items section missing")
	var section: Dictionary = items
	var stash: Array[PodSlot] = []
	if not _read_slots(section.get("stash", []), stash, "stash"):
		return false
	profile.stash.slots = stash
	if not _read_slots(section.get("claims", []), profile.claims, "claims"):
		return false
	var loadout: Variant = section.get("loadout", { })
	if not loadout is Dictionary:
		return _fail("loadout is not an object")
	var rack: Variant = section.get("rack", { })
	if not rack is Dictionary:
		return _fail("rack is not an object")
	return (
		_read_places(loadout, LOADOUT_KEYS, profile.guns, "loadout")
		and _read_places(loadout, GEAR_KEYS, profile.gear, "loadout")
		and _read_places(rack, GEAR_KEYS, profile.rack, "rack")
	)


## Reads the `keys` of `section` into the places of `into`, null where empty.
func _read_places(
	section: Dictionary,
	keys: Array[String],
	into: Array[PodSlot],
	where: String,
) -> bool:
	for k: int in keys.size():
		if section.has(keys[k]):
			var held: Array[PodSlot] = []
			if not _read_slots([section[keys[k]]], held, where):
				return false
			into[k] = held[0]
	return true


func _read_slots(raw: Variant, out: Array[PodSlot], where: String) -> bool:
	if not raw is Array:
		return _fail("%s is not a list" % where)
	for entry: Variant in raw:
		if not entry is Dictionary:
			return _fail("%s has an entry that is not an object" % where)
		var id: String = str(entry.get("id", ""))
		var count: int = int(entry.get("count", 0))
		if id.is_empty() or count <= 0:
			return _fail("%s has an entry with no id or count" % where)
		if _catalog != null and _catalog.item(id) == null:
			return _fail("%s holds an unknown item '%s'" % [where, id])
		var slot: PodSlot = PodSlot.make(int(entry.get("uid", 0)), id, count)
		if entry.get("buffs") is Array:
			_read_lines(entry, slot)
		slot.is_copy = bool(entry.get("copy", false))
		if not _read_fitted(entry, slot, where):
			return false
		out.append(slot)
	return true


## A piece's lines. One from before Draft 76 has no grades: it is left with
## none, and _fresh_lines gives it new ones.
func _read_lines(entry: Dictionary, slot: PodSlot) -> void:
	var lines := PackedStringArray(entry["buffs"])
	var grades: Variant = entry.get("grades")
	if not grades is Array or (grades as Array).size() != lines.size():
		return
	for stat: String in lines:
		if _catalog != null and not _catalog.gear.buffs.has(stat):
			return
	slot.buffs = lines
	for grade: Variant in grades:
		slot.grades.append(clampi(int(grade), 0, GearRules.GRADES - 1))


## New lines for gear saved without any.
func _fresh_lines(profile: Profile) -> void:
	if _catalog == null:
		return
	for slots: Array[PodSlot] in [profile.stash.slots, profile.claims, profile.gear, profile.rack]:
		GearRolls.fill(slots, _catalog, profile.offer_seed)


## The mods on a gun and the one in its off hand (Draft 58).
func _read_fitted(entry: Dictionary, slot: PodSlot, where: String) -> bool:
	if entry.get("mods") is Array:
		slot.mods = PackedStringArray(entry["mods"])
		for id: String in slot.fitted():
			if _catalog != null and _catalog.mod(id) == null:
				return _fail("%s holds a gun with an unknown mod '%s'" % [where, id])
	if not entry.has("off_hand"):
		return true
	var held: Array[PodSlot] = []
	if not _read_slots([entry["off_hand"]], held, where):
		return false
	if held[0].item_id != slot.item_id or held[0].off_hand != null:
		return _fail("%s holds a pair that does not match" % where)
	slot.off_hand = held[0]
	return true


func _read_unlocks(raw: Variant, profile: Profile) -> bool:
	if not raw is Dictionary:
		return _fail("unlocks is not an object")
	for key: Variant in raw:
		var id: String = str(key)
		if _catalog != null and _catalog.item(id) != null:
			return _fail("unlocks holds the item '%s' (items and unlocks never mix)" % id)
		profile.unlocks[id] = int(raw[key])
	return true


func _read_quests(raw: Variant, profile: Profile) -> bool:
	if not raw is Dictionary:
		return _fail("quests is not an object")
	for key: Variant in raw:
		var state: String = str(raw[key])
		if not QUEST_STATES.has(state):
			return _fail("quest '%s' has an unknown state '%s'" % [key, state])
		profile.quests[str(key)] = state
	return true


func _read_counts(raw: Variant, out: Dictionary[String, int], where: String) -> bool:
	if not raw is Dictionary:
		return _fail("%s is not an object" % where)
	for key: Variant in raw:
		out[str(key)] = maxi(int(raw[key]), 0)
	return true


static func _read_plain(data: Dictionary, profile: Profile) -> void:
	profile.slot = int(data.get("slot", Profile.NO_SLOT))
	# Only pointers: an id the game no longer has tracks nothing (TrackList.of).
	if data.get("tracked") is Array:
		profile.tracked.assign(PackedStringArray(data["tracked"]))
	profile.last_hulk = int(data.get("last_hulk", 0))
	profile.debug = bool(data.get("debug", false))
	profile.saved_at = str(data.get("saved_at", ""))
	profile.run_in_progress = bool(data.get("run_in_progress", false))
	var run: Dictionary = data.get("run", { }) if data.get("run") is Dictionary else { }
	if run.get("guns") is Array:
		profile.run_guns = PackedStringArray(run["guns"])
	profile.run_freebie = bool(run.get("freebie", false))
	profile.run_gear = maxi(int(run.get("gear", 0)), 0)
	profile.bit_pool.bits = maxi(int(data.get("bit_pool", 0)), 0)
	var stats: Dictionary = data.get("stats", { }) if data.get("stats") is Dictionary else { }
	profile.runs = int(stats.get("runs", 0))
	profile.extracted = int(stats.get("extracted", 0))
	profile.died = int(stats.get("died", 0))
	profile.lost_at_close = int(stats.get("lost_at_close", 0))
	profile.next_uid = maxi(int(data.get("next_uid", 1)), 1)
	var offer: Dictionary = data.get("offer", { }) if data.get("offer") is Dictionary else { }
	profile.offer_seed = int(offer.get("seed", 0))
	profile.launches = maxi(int(offer.get("launches", 0)), 0)
	profile.offer_window = maxi(int(offer.get("window", 0)), 0)
	profile.event_window = maxi(int(offer.get("event_window", 0)), 0)


static func _summons_out(profile: Profile) -> Array:
	return profile.summons.map(
		func(summon: HulkSummon) -> Variant:
			return summon.to_dict() if summon != null else null,
	)


static func _read_rituals(data: Dictionary, profile: Profile) -> void:
	var rites: Dictionary = data.get("rituals", { }) if data.get("rituals") is Dictionary else { }
	profile.ritual_level = maxi(int(rites.get("level", 0)), 0)
	profile.rituals_done = maxi(int(rites.get("done", 0)), 0)
	profile.part_misses = maxi(int(rites.get("part_misses", 0)), 0)
	var offer: Dictionary = data.get("offer", { }) if data.get("offer") is Dictionary else { }
	profile.event_level = maxi(int(offer.get("event_level", 0)), 0)
	var held: Array = offer.get("summons", []) if offer.get("summons") is Array else []
	for k: int in mini(held.size(), profile.summons.size()):
		profile.summons[k] = HulkSummon.from_dict(held[k])


## The shops' stock. Not the player's goods, so anything odd in it is dropped
## and the shops stock up again, rather than the save being refused.
func _read_shops(data: Dictionary, profile: Profile) -> void:
	var shops: Dictionary = data.get("shops", { }) if data.get("shops") is Dictionary else { }
	profile.shop_window = maxi(int(shops.get("window", 0)), 0)
	var lots: Dictionary = shops.get("lots", { }) if shops.get("lots") is Dictionary else { }
	for npc: Variant in lots:
		if not lots[npc] is Array or (lots[npc] as Array).size() != ShopStock.LOTS:
			continue
		var ids: Array[String] = []
		for id: Variant in lots[npc]:
			if str(id).is_empty() or _catalog == null or _catalog.item(str(id)) != null:
				ids.append(str(id))
		if ids.size() == ShopStock.LOTS:
			profile.shop_lots[str(npc)] = ids


static func _slot_out(slot: PodSlot) -> Dictionary:
	var out: Dictionary = { "uid": slot.uid, "id": slot.item_id, "count": slot.count }
	if not slot.buffs.is_empty():
		out["buffs"] = Array(slot.buffs)
		var grades: Array[int] = []
		for line: int in slot.buffs.size():
			grades.append(slot.grade_of(line))
		out["grades"] = grades
	if slot.is_copy:
		out["copy"] = true
	if not slot.fitted().is_empty():
		out["mods"] = Array(slot.mods)
	if slot.off_hand != null:
		out["off_hand"] = _slot_out(slot.off_hand)
	return out


func _fail(message: String) -> bool:
	error = message
	return false
