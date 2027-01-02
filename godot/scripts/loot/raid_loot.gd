class_name RaidLoot
extends RefCounted
## One raid's loot, scene-free: rolls tables into bursts on the ground, runs
## the magnet, and applies what the player picks up. Bits (pixels on the
## ground, one per bit) go to the haul;
## stims and grenades apply at once (run power); everything else is
## take-home loot in the haul. Pickup events feed the cues and the HUD toast;
## the caller clears them each tick. Only drops that carry an item raise a
## burst event, so bits-only kills stay quiet (Draft 19, N3).

const BOUGHT := &"bought"
const SHORT := &"short"
const FULL := &"full"

var catalog: ItemCatalog
var rules: LootRulesDef
var ground: GroundLoot
var haul := RaidHaul.new()
var roller: LootRoller
var consumables: Consumables
## Extra magnet radius from gear and buffs (none yet).
var magnet_bonus: float = 0.0
## Drops this tick that carried at least one item (the loot_burst cue).
var bursts := PackedVector2Array()
## A table's own burst cue (the nest's loot_jackpot) and where it played.
var burst_cues: Array[StringName] = []
var burst_cue_at := PackedVector2Array()
## Where a lucky drop landed this tick (better than this hulk should give).
var lucky_at := PackedVector2Array()
## Where a blueprint landed this tick, and what it teaches.
var blueprints_at := PackedVector2Array()
var blueprint_names := PackedStringArray()
## Where a monster part landed this tick (Draft 59).
var parts_at := PackedVector2Array()
var picked_bits := PackedVector2Array()
var picked_power := PackedVector2Array()
var picked_items := PackedVector2Array()
var picked_rare := PackedVector2Array()
## Gear: bits found are worth this much more (the fraction is carried over).
var bits_scale: float = 1.0
var _bits_owed: float = 0.0
## Bits spent at vending machines this raid (dev run log).
var bits_spent: int = 0
## Rare-or-better take-home pickups this tick, for the HUD toast.
var toasts: Array[ItemDef] = []
## What the player is saving up for, and how many of its parts are at home
## (Draft 67): a part still short gets a ticket, however common it is.
var tracked := TrackList.new()
var parts_at_home: Dictionary[String, int] = { }

## Stim and grenade item ids, by kind.
var _kit_ids: Dictionary[String, PackedStringArray] = {
	"stim": PackedStringArray(),
	"grenade": PackedStringArray(),
}
## Which kinds were at their cap when last looked.
var _full := PackedStringArray()


func _init(item_catalog: ItemCatalog, loot_rules: LootRulesDef, rng_seed: int) -> void:
	catalog = item_catalog
	rules = loot_rules
	ground = GroundLoot.new(item_catalog, loot_rules, rng_seed)
	roller = LootRoller.new(item_catalog, rng_seed + 1)
	roller.biome_parts.share = loot_rules.biome_share
	for item_id: String in item_catalog.items:
		var kind: String = item_catalog.item(item_id).kind
		if _kit_ids.has(kind):
			_kit_ids[kind].append(item_id)


## Rolls `table_id` at loot `quality` (0-100) and `amount` and bursts it out at
## `at`. What lands never changes after. `family` is the biome's part family
## for a container (BiomeParts). Returns the drop.
func drop_from(
	table_id: String,
	at: Vector2,
	quality: float,
	amount: float = 1.0,
	family: String = "",
) -> LootDrop:
	var table: LootTableDef = catalog.table(table_id)
	var drop: LootDrop = roller.roll(table, quality, amount, family)
	if drop.is_empty():
		return drop
	_note_blueprints(drop.ids, at)
	ground.burst(at, drop, table.burst_waves, table.burst_speed_scale)
	if not drop.ids.is_empty():
		bursts.append(at)
	if drop.lucky:
		lucky_at.append(at)
	if not table.burst_cue.is_empty():
		burst_cues.append(table.burst_cue)
		burst_cue_at.append(at)
	return drop


## A monster part thrown out at `at`. A full floor gives it straight to you: it
## is too rare to lose to the ground cap.
func drop_part(item_id: String, at: Vector2) -> void:
	parts_at.append(at)
	if ground.add_piece(at, item_id, 1, true) < 0:
		_apply(item_id, 1, at)


## A few bits thrown out at `at`, on top of any drop (the Prospector).
func drop_bits(amount: int, at: Vector2) -> void:
	ground.grains.burst(at, amount, 1, rules.grain_speed_scale)


## What this hulk's loot can be (Draft 41). The raid calls this at its start.
func limit_to(difficulty: DifficultyDef) -> void:
	roller.top_tier = difficulty.top_tier()
	roller.lucky_chance = difficulty.lucky_chance


## Blueprints in `stash` never drop (Draft 29: one unlocks the craft for good,
## so a second is a dupe). The raid calls this at its start.
func exclude_owned(stash: Stash) -> void:
	for id: String in catalog.items:
		if catalog.items[id].kind == "blueprint" and stash.count_of(id) > 0:
			roller.excluded[id] = true


## Known blueprints never drop either (Draft 51).
func exclude_learned(blueprint_ids: PackedStringArray) -> void:
	for id: String in blueprint_ids:
		roller.excluded[id] = true


## Flesh gun and flesh mod blueprints stay out of the loot until the Doctor's upgrade.
func exclude_flesh(is_flesh: Callable) -> void:
	for id: String in catalog.items:
		var gun: ItemDef = catalog.item(catalog.items[id].unlocks)
		if gun != null and gun.kind == "weapon" and is_flesh.call(gun.weapon):
			roller.excluded[id] = true
		elif gun != null and gun.kind == "mod" and _for_flesh(catalog.mod(gun.id), is_flesh):
			roller.excluded[id] = true


static func _for_flesh(mod: ModDef, is_flesh: Callable) -> bool:
	if mod == null or mod.fits == ModDef.METAL:
		return false
	return mod.fits == ModDef.FLESH or is_flesh.call(mod.fits)


## A quest that asks for a blueprint brings the known ones back into the loot,
## or it could never be done once every one is learned.
func allow_wanted(tracker: QuestTracker) -> void:
	for id: String in roller.excluded.keys():
		if tracker.wants_item(catalog.item(id)):
			roller.excluded.erase(id)


## A blueprint that dropped this raid never drops again in it, and is an event.
func _note_blueprints(ids: PackedStringArray, at: Vector2) -> void:
	for id: String in ids:
		var def: ItemDef = catalog.item(id)
		if def != null and def.kind == "blueprint":
			roller.excluded[id] = true
			var made: ItemDef = catalog.item(def.unlocks)
			blueprints_at.append(at)
			blueprint_names.append(made.name if made != null else def.name)


func step(delta: float, grid: RoomGrid, player_pos: Vector2) -> void:
	_refuse_when_full()
	ground.step(delta, grid, player_pos, rules.magnet(magnet_bonus))
	for k: int in ground.collected_ids.size():
		_apply(ground.collected_ids[k], ground.collected_counts[k], ground.collected_at[k])
	ground.clear_collected()
	_collect_bits(ground.grains)


## Bit pixels that reached the player this tick: their bits go to the haul,
## and one pickup_bits event per tick (a stream of pixels makes a rattle).
func _collect_bits(grains: BitGrains) -> void:
	if grains.collected_value > 0:
		_find_bits(grains.collected_value)
		picked_bits.append(grains.collected_at)
	grains.clear_collected()


func _find_bits(amount: int) -> void:
	_bits_owed += amount * bits_scale
	var whole: int = floori(_bits_owed + 0.0001)
	_bits_owed -= whole
	haul.add_bits(whole)


## Stims and grenades you have no room for are left on the ground, so they
## wait for you to come back rather than being wasted.
func _refuse_when_full() -> void:
	var now := PackedStringArray()
	if consumables != null and consumables.stims >= consumables.max_stims:
		now.append("stim")
	if consumables != null and consumables.grenades >= consumables.max_grenades:
		now.append("grenade")
	if now == _full:
		return
	_full = now
	var ids := PackedStringArray()
	for kind: String in now:
		ids.append_array(_kit_ids[kind])
	ground.set_refused(ids)


## Buys one `item_id` for `price` bits (a vending machine): applied at once
## like a pickup. Returns BOUGHT, SHORT (not enough bits) or FULL (that kit
## item is at its cap, or not something that can be bought); a refusal
## spends nothing.
func buy(item_id: String, price: int) -> StringName:
	var def: ItemDef = catalog.item(item_id)
	if def == null or not def.is_run_power() or def.kind == "bits" or _at_cap(def):
		return FULL
	if not haul.spend_bits(price):
		return SHORT
	bits_spent += price
	_apply_power(def, 1)
	return BOUGHT


func _at_cap(def: ItemDef) -> bool:
	match def.kind:
		"stim":
			return consumables == null or consumables.stims >= consumables.max_stims
		"grenade":
			return consumables == null or consumables.grenades >= consumables.max_grenades
	return true


## Total carried value for the HUD (bits plus recycle value of items).
func haul_value() -> int:
	return haul.value(catalog)


func clear_events() -> void:
	bursts.clear()
	burst_cues.clear()
	burst_cue_at.clear()
	lucky_at.clear()
	blueprints_at.clear()
	blueprint_names.clear()
	parts_at.clear()
	picked_bits.clear()
	picked_power.clear()
	picked_items.clear()
	picked_rare.clear()
	toasts.clear()


func _apply(item_id: String, amount: int, at: Vector2) -> void:
	var def: ItemDef = catalog.item(item_id)
	if item_id == GroundLoot.BITS or def == null:
		_find_bits(amount)
		picked_bits.append(at)
		return
	if def.is_run_power():
		_apply_power(def, amount)
		picked_power.append(at)
		return
	var was_short: bool = _is_short(item_id)
	haul.add_item(item_id, amount)
	if was_short or def.tier >= Rarity.RARE or def.kind == "blueprint" or def.kind == "monster_part":
		picked_rare.append(at)
		toasts.append(def)
	else:
		picked_items.append(at)


func track(wanted: TrackList, stash: Stash) -> void:
	tracked = wanted
	parts_at_home.clear()
	for part: String in tracked.parts:
		parts_at_home[part] = stash.count_of(part)


## `item_id` is a part of what is tracked, and there are not enough of it yet.
func _is_short(item_id: String) -> bool:
	return held_of(item_id) < int(tracked.parts.get(item_id, 0))


## At home and on you together.
func held_of(item_id: String) -> int:
	return parts_at_home.get(item_id, 0) + int(haul.items.get(item_id, 0))


## "1 of 4 for Shotgun" for a part of what is tracked, else "".
func tracked_words(item_id: String) -> String:
	return tracked.pickup_words(item_id, held_of(item_id))


func _apply_power(def: ItemDef, amount: int) -> void:
	var total: int = roundi(def.power * amount)
	match def.kind:
		"stim":
			if consumables != null:
				consumables.add_stims(total)
		"grenade":
			if consumables != null:
				consumables.add_grenades(total)
		"bits":
			haul.add_bits(total)
