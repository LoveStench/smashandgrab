class_name OfferRules
extends RefCounted
## How the hulk offer moves on in a profile (Drafts 44-45): windows only ever
## move forwards (a PC clock set back keeps the offer), a new small window
## clears the rerolls bought, and a reroll costs a flat price in bits. Pure.


## Moves `profile` to the windows of `now`; true if anything changed.
static func advance(profile: Profile, def: OfferDef, now: int) -> bool:
	var changed: bool = false
	var small: int = HulkOffer.window(now, def.small_window_seconds)
	if small > profile.offer_window:
		profile.offer_window = small
		profile.offer_rerolls = 0
		changed = true
	var event: int = HulkOffer.window(now, def.event_window_seconds)
	if event > profile.event_window:
		profile.event_window = event
		changed = true
	return changed


static func can_reroll(profile: Profile, def: OfferDef) -> bool:
	return profile.bit_pool.bits >= def.reroll_bits


## Pays for a reroll of the small hulks; false (and no change) if short.
static func reroll(profile: Profile, def: OfferDef) -> bool:
	if not can_reroll(profile, def):
		return false
	profile.bit_pool.bits -= def.reroll_bits
	profile.offer_rerolls += 1
	return true


## Seconds until the small hulks change on their own.
static func small_seconds_left(profile: Profile, def: OfferDef, now: int) -> int:
	return HulkOffer.seconds_left(now, profile.offer_window, def.small_window_seconds)


## Seconds until the event hulk leaves.
static func event_seconds_left(profile: Profile, def: OfferDef, now: int) -> int:
	return HulkOffer.seconds_left(now, profile.event_window, def.event_window_seconds)
