class_name HulkOffer
extends RefCounted
## What is on offer at a moment (DESIGN §5 and §8, Drafts 43-45): the big
## event hulk of the current event window, then the three small hulks of the
## current small window and reroll count. Windows are whole periods of real
## time since the Unix epoch, so an offer is worked out, not stored: the same
## save at the same time gives the same hulks. Every offer holds a hulk of a
## low difficulty and one of a high (the event hulk counts). Pure.

## Seed steps between windows and rerolls (primes, so streams don't line up).
const SMALL_STEP := 7919
const REROLL_STEP := 104729
const EVENT_STEP := 15485863


## The window `now` (Unix seconds) falls in, for windows `length` seconds long.
static func window(now: int, length: int) -> int:
	return floori(now / float(maxi(length, 1)))


## Seconds until window `index` ends.
static func seconds_left(now: int, index: int, length: int) -> int:
	return maxi((index + 1) * length - now, 0)


## The event hulk first, then the small hulks.
static func roll(
	content: LevelContent,
	def: OfferDef,
	offer_seed: int,
	small_window: int,
	rerolls: int,
	event_window: int,
) -> Array[HulkDef]:
	var hulks: Array[HulkDef] = [event_hulk(content, def, offer_seed + event_window * EVENT_STEP)]
	var small_seed: int = offer_seed + small_window * SMALL_STEP + rerolls * REROLL_STEP
	hulks.append_array(HulkSet.offer(content, small_seed))
	var rng := RandomNumberGenerator.new()
	rng.seed = small_seed
	guarantee(hulks, content.difficulties, def, rng)
	return hulks


## The big hulk: every implemented biome, the event size and air.
static func event_hulk(content: LevelContent, def: OfferDef, seed_value: int) -> HulkDef:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var names: PackedStringArray = def.event_names
	var hulk: HulkDef = HulkDef.make(
		names[rng.randi_range(0, names.size() - 1)] if not names.is_empty() else "The Leviathan",
		content.implemented_biomes(),
		Vector2i(def.event_width, def.event_height),
		DifficultyDef.pick(content.difficulties, rng),
		rng.randi_range(1, 2147483646),
	)
	hulk.is_event = true
	hulk.air_seconds = def.event_air_seconds
	hulk.picture_angle = rng.randf() * TAU
	return hulk


## Makes sure `hulks` hold a low and a high difficulty, changing small hulks
## only (never the event), and never the one that holds the other end.
static func guarantee(
	hulks: Array[HulkDef],
	all: Array[DifficultyDef],
	def: OfferDef,
	rng: RandomNumberGenerator,
) -> void:
	var low: Array[DifficultyDef] = _of(all, def.low_difficulties)
	var high: Array[DifficultyDef] = _of(all, def.high_difficulties)
	var low_at: int = _holder(hulks, def.low_difficulties)
	if low_at < 0 and not low.is_empty():
		low_at = _spare(hulks, def.high_difficulties)
		hulks[low_at].difficulty = DifficultyDef.pick(low, rng)
	if _holder(hulks, def.high_difficulties) < 0 and not high.is_empty():
		var at: int = _spare(hulks, def.low_difficulties, low_at)
		hulks[at].difficulty = DifficultyDef.pick(high, rng)


## Index of the first hulk whose difficulty is in `ids`, or -1.
static func _holder(hulks: Array[HulkDef], ids: PackedStringArray) -> int:
	for k: int in hulks.size():
		if ids.has(hulks[k].difficulty.id):
			return k
	return -1


## The last small hulk that is not `keep` and, if possible, not in `avoid`.
static func _spare(hulks: Array[HulkDef], avoid: PackedStringArray, keep: int = -1) -> int:
	var fallback: int = -1
	for k: int in range(hulks.size() - 1, -1, -1):
		if hulks[k].is_event or k == keep:
			continue
		if not avoid.has(hulks[k].difficulty.id):
			return k
		if fallback < 0:
			fallback = k
	return fallback


static func _of(all: Array[DifficultyDef], ids: PackedStringArray) -> Array[DifficultyDef]:
	var picked: Array[DifficultyDef] = []
	for d: DifficultyDef in all:
		if ids.has(d.id):
			picked.append(d)
	return picked
