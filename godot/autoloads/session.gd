extends Node
## The current profile (Stage 5): what the player owns between raids, the
## stash (items) and the bit pool (currency) kept apart, plus quests, stats
## and the run flag. `slot` 0 = a dev or test session that is never saved;
## SaveStore writes a slotted profile.
## Also the hulks (Stage 4 plan D6; Drafts 44-45): the level content, the
## hulks on offer now (HulkOffer: the event hulk, then three small ones,
## worked out from the profile's offer seed, windows and rituals) and the one
## the next generated raid uses. Choosing a hulk does not use it up: each
## launch builds a new part of it.

var profile := Profile.new()
## Forwarded to the profile, so callers read and write it unchanged.
var stash: Stash:
	get:
		return profile.stash
	set(value):
		profile.stash = value
var bit_pool: BitPool:
	get:
		return profile.bit_pool
	set(value):
		profile.bit_pool = value
var offer_seed: int:
	get:
		return profile.offer_seed
	set(value):
		profile.offer_seed = value
## The hulks on offer, as last worked out (see offer()).
var hulk_offer: Array[HulkDef] = []
## Unix seconds the offer clocks read; -1 means the real clock (tests set it).
var clock_override: int = -1
## The hulk the next generated raid is built from.
var hulk: HulkDef

var _content: LevelContent
var _catalog: ItemCatalog
var _progression: ProgressionContent
var _prebuild: LevelPrebuild
var _offer_def: OfferDef
var _rituals: RitualDef
var _shops: ShopDef
var _offer_key: Array = []


func _ready() -> void:
	offer_seed = int(Time.get_unix_time_from_system()) % 1000000 + 1


## Empties both (dev key F7 empties the stash only; tests reset everything).
func reset() -> void:
	var seed_value: int = offer_seed
	profile = Profile.new()
	profile.offer_seed = seed_value
	hulk_offer.clear()
	hulk = null
	drop_prebuild()
	clock_override = -1
	level_content().done_quests.clear()
	level_content().available_quests.clear()


## Chunks, biomes, quests and generator numbers, loaded once.
func level_content() -> LevelContent:
	if _content == null:
		_content = GameData.level_content()
	return _content


## Every item, mod and loot table, loaded once and shared: reading them all
## takes about 140 ms, a visible hitch. Look only, never change it.
func catalog() -> ItemCatalog:
	if _catalog == null:
		_catalog = GameData.catalog()
	return _catalog


## Trees, side quests and progression numbers, loaded once.
func progression() -> ProgressionContent:
	if _progression == null:
		_progression = GameData.progression()
	return _progression


## What the profile's upgrades add up to now.
func upgrades() -> Upgrades:
	return Upgrades.of(profile, progression())


func offer_def() -> OfferDef:
	if _offer_def == null:
		_offer_def = GameData.offer()
	return _offer_def


func rituals() -> RitualDef:
	if _rituals == null:
		_rituals = GameData.rituals()
	return _rituals


func shops() -> ShopDef:
	if _shops == null:
		_shops = GameData.shops()
	return _shops


func now() -> int:
	return clock_override if clock_override >= 0 else int(Time.get_unix_time_from_system())


## The hulks on offer now: the event hulk first, then the three small ones.
## Worked out again only when a window moves on or a ritual is done.
func offer() -> Array[HulkDef]:
	OfferRules.advance(profile, offer_def(), now())
	var key: Array = [
		offer_seed,
		profile.offer_window,
		profile.event_window,
		profile.rituals_done,
		profile.ritual_level,
		FirstRun.holds_easy(profile),
	]
	if hulk_offer.is_empty() or key != _offer_key:
		hulk_offer = HulkOffer.roll(level_content(), offer_def(), rituals(), profile)
		_offer_key = key
	return hulk_offer


## Takes `picked` for the next raid, as a new part of it (Draft 45). Use the
## hulk as seen, even if the offer moved on meanwhile (Draft 44).
func choose_hulk(picked: HulkDef) -> HulkDef:
	hulk = picked.for_launch(profile.launches)
	profile.launches += 1
	return hulk


## Starts building the chosen hulk's level on a worker thread (at LAUNCH).
func prebuild_level() -> void:
	if hulk == null:
		return
	_prebuild = LevelPrebuild.new()
	_prebuild.start(level_content(), hulk, GameData.hulk_tiles())


## Whether take_build() would not have to wait for the worker.
func is_prebuilt() -> bool:
	return _prebuild == null or _prebuild.is_done()


## The level for the current hulk: the prebuilt one if it is for this hulk,
## otherwise built now.
func take_level() -> GeneratedLevel:
	return take_build().take()


## The same with its parsed layout and painted floor, finished.
func take_build() -> LevelPrebuild:
	var for_hulk: HulkDef = current_hulk()
	var built: LevelPrebuild = _prebuild
	if built != null and built.hulk == for_hulk:
		_prebuild = null
	else:
		built = LevelPrebuild.new()
		built.start(level_content(), for_hulk, GameData.hulk_tiles())
	built.take()
	return built


## Takes hulk `index` of the offer now.
func choose(index: int) -> HulkDef:
	var hulks: Array[HulkDef] = offer()
	return choose_hulk(hulks[clampi(index, 0, hulks.size() - 1)])


## Plays `loaded` (a slot continued or a new game): its offer comes back.
func use_profile(loaded: Profile) -> void:
	profile = loaded
	hulk_offer.clear()
	hulk = null
	sync_quests()


## The hulk the next generated raid uses (the first small hulk on offer if
## none was chosen, as when a raid is started without the mothership).
func current_hulk() -> HulkDef:
	if hulk == null:
		choose(1)
	return hulk


## Tells the generator which quests this save has done or only made available
## (after loading a profile, an accept or a hand-in): their rooms are not placed.
func sync_quests() -> void:
	var done: Dictionary[String, bool] = { }
	for id: String in QuestRules.done_ids(profile):
		done[id] = true
	level_content().done_quests = done
	var available: Dictionary[String, bool] = { }
	for quest: QuestDef in level_content().quests.values():
		if QuestRules.is_available(profile, quest):
			available[quest.id] = true
	level_content().available_quests = available


## Forgets a prebuild (waiting for its worker to finish).
func drop_prebuild() -> void:
	if _prebuild != null:
		_prebuild.take()
		_prebuild = null
