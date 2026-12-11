extends Node
## The current profile (Stage 5): what the player owns between raids, the
## stash (items) and the bit pool (currency) kept apart, plus quests, stats
## and the run flag. `slot` 0 = a dev or test session that is never saved;
## SaveStore writes a slotted profile.
## Also the hulks (Stage 4 plan D6): the level content, the three hulks on
## offer and the one the next generated raid uses. Each offer's seed is the
## session's offer seed stepped by the offers made, so a session is
## reproducible from its offer seed. The count moves on when a hulk is
## chosen, not when the offer is made, so a reload shows the same three
## (Draft 31).

const OFFER_STEP := 7919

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
var offers_made: int:
	get:
		return profile.offers_made
	set(value):
		profile.offers_made = value
## The hulks on offer (empty once one is chosen, until the next offer).
var hulk_offer: Array[HulkDef] = []
## The hulk the next generated raid is built from.
var hulk: HulkDef

var _content: LevelContent


func _ready() -> void:
	offer_seed = int(Time.get_unix_time_from_system()) % 1000000 + 1


## Empties both (dev key F7 empties the stash only; tests reset everything).
func reset() -> void:
	var seed_value: int = offer_seed
	profile = Profile.new()
	profile.offer_seed = seed_value
	hulk_offer.clear()
	hulk = null
	level_content().done_quests.clear()
	level_content().available_quests.clear()


## Chunks, biomes, quests and generator numbers, loaded once.
func level_content() -> LevelContent:
	if _content == null:
		_content = GameData.level_content()
	return _content


## The current offer, making one if there is none.
func offer() -> Array[HulkDef]:
	if hulk_offer.is_empty():
		hulk_offer = HulkSet.offer(level_content(), offer_seed + offers_made * OFFER_STEP)
	return hulk_offer


## Takes hulk `index` of the offer for the next raid; the offer is used up.
func choose(index: int) -> HulkDef:
	var hulks: Array[HulkDef] = offer()
	hulk = hulks[clampi(index, 0, hulks.size() - 1)]
	hulk_offer = []
	offers_made += 1
	return hulk


## Plays `loaded` (a slot continued or a new game): its offer comes back.
func use_profile(loaded: Profile) -> void:
	profile = loaded
	hulk_offer.clear()
	hulk = null
	sync_quests()


## The hulk the next generated raid uses (the first of an offer if none was
## chosen, as on the very first raid).
func current_hulk() -> HulkDef:
	if hulk == null:
		choose(0)
	return hulk


## Tells the generator which quests this save has done or only made available
## (after loading a profile, an accept or a hand-in): their rooms are not placed.
func sync_quests() -> void:
	var done: Dictionary[String, bool] = { }
	for id: String in QuestRules.done_ids(profile):
		done[id] = true
	level_content().done_quests = done
	var available: Dictionary[String, bool] = { }
	for id: String in QuestRules.available_ids(profile):
		available[id] = true
	level_content().available_quests = available
