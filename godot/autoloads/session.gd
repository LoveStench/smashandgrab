extends Node
## What the player owns between raids, for this session only (Stage 3b plan
## D1): the stash (items) and the bit pool (currency), kept apart. Nothing is
## saved yet; save slots arrive with the mothership (Stage 5).
## Also the hulks (Stage 4 plan D6): the level content, the three hulks on
## offer and the one the next generated raid uses. Each offer's seed is the
## session's offer seed stepped by the offers made, so a session is
## reproducible from its offer seed.

const OFFER_STEP := 7919

var stash := Stash.new()
var bit_pool := BitPool.new()
## The hulks on offer (empty once one is chosen, until the next offer).
var hulk_offer: Array[HulkDef] = []
## The hulk the next generated raid is built from.
var hulk: HulkDef
var offer_seed: int = 0
var offers_made: int = 0

var _content: LevelContent


func _ready() -> void:
	offer_seed = int(Time.get_unix_time_from_system()) % 1000000 + 1


## Empties both (dev key F7 empties the stash only; tests reset everything).
func reset() -> void:
	stash = Stash.new()
	bit_pool = BitPool.new()
	hulk_offer.clear()
	hulk = null
	offers_made = 0


## Chunks, biomes, quests and generator numbers, loaded once.
func level_content() -> LevelContent:
	if _content == null:
		_content = GameData.level_content()
	return _content


## The current offer, making one if there is none.
func offer() -> Array[HulkDef]:
	if hulk_offer.is_empty():
		hulk_offer = HulkSet.offer(level_content(), offer_seed + offers_made * OFFER_STEP)
		offers_made += 1
	return hulk_offer


## Takes hulk `index` of the offer for the next raid; the offer is used up.
func choose(index: int) -> HulkDef:
	var hulks: Array[HulkDef] = offer()
	hulk = hulks[clampi(index, 0, hulks.size() - 1)]
	hulk_offer = []
	return hulk


## The hulk the next generated raid uses (the first of an offer if none was
## chosen, as on the very first raid).
func current_hulk() -> HulkDef:
	if hulk == null:
		choose(0)
	return hulk
