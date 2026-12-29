class_name HulkOffer
extends RefCounted
## What is on offer at a moment (DESIGN §5 and §8, Drafts 43-45 and 59): the
## big event hulk of the current event window, then the three small hulks of
## the current small window, with the ones rituals called in their places, and at
## high ritual levels one more to gear up on (Draft 87).
## Windows are whole periods of real time since the Unix epoch, so an offer is
## worked out from the profile, not stored: the same save at the same time
## gives the same hulks. The ritual level sets what each can roll. Pure.

## Seed steps between windows (primes, so streams don't line up).
const SMALL_STEP := 7919
const EVENT_STEP := 15485863
const GEAR_STEP := 104729


## The window `now` (Unix seconds) falls in, for windows `length` seconds long.
static func window(now: int, length: int) -> int:
	return floori(now / float(maxi(length, 1)))


## Seconds until window `index` ends.
static func seconds_left(now: int, index: int, length: int) -> int:
	return maxi((index + 1) * length - now, 0)


## The event hulk first, then the small hulks, each as the Deepenings leave it.
## The event hulk keeps the odds of the level it arrived at, so a ritual never
## swaps it.
static func roll(
	content: LevelContent,
	def: OfferDef,
	rites: RitualDef,
	profile: Profile,
) -> Array[HulkDef]:
	var hulks: Array[HulkDef] = [
		event_hulk(
			content,
			def,
			profile.offer_seed + profile.event_window * EVENT_STEP,
			RitualRules.hardest_two(rites.odds_at(profile.event_level)),
		),
	]
	hulks.append_array(
		HulkSet.offer(
			content,
			profile.offer_seed + profile.offer_window * SMALL_STEP,
			rites.odds_at(profile.ritual_level),
		)
	)
	for k: int in profile.summons.size():
		if profile.summons[k] != null:
			hulks[k + 1] = HulkSet.summoned(content, profile.summons[k])
	if profile.ritual_level >= def.gear_from_level:
		var seed_value: int = profile.offer_seed + (profile.offer_window + 1) * GEAR_STEP
		hulks.append(HulkSet.for_gear(content, seed_value, def.gear_odds, hulks))
	for hulk: HulkDef in hulks:
		hulk.difficulty = RitualRules.deepened(rites, hulk.difficulty, profile.ritual_level)
		hulk.prize = content.prizes.id_for(hulk)
		content.infestations.settle(hulk)
	HulkLook.spread(hulks, content.looks)
	return hulks


## The big hulk: every implemented biome, the event size and air.
static func event_hulk(
	content: LevelContent,
	def: OfferDef,
	seed_value: int,
	odds: Dictionary = { },
) -> HulkDef:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var names: PackedStringArray = def.event_names
	var hulk: HulkDef = HulkDef.make(
		names[rng.randi_range(0, names.size() - 1)] if not names.is_empty() else "The Leviathan",
		content.implemented_biomes(),
		Vector2i(def.event_width, def.event_height),
		DifficultyDef.pick(content.difficulties, rng, odds),
		rng.randi_range(1, 2147483646),
	)
	hulk.is_event = true
	hulk.air_seconds = def.event_air_seconds
	hulk.picture_roll = rng.randf()
	return hulk
