class_name OfferRules
extends RefCounted
## How the hulk offer moves on in a profile (Drafts 44-45 and 59): windows only
## ever move forwards (a PC clock set back keeps the offer). A new small window
## sends the hulks rituals called away, but for one held for a bounty; a new event hulk takes the ritual level
## it arrives at. Pure.


## Moves `profile` to the windows of `now`; true if anything changed.
static func advance(profile: Profile, def: OfferDef, now: int) -> bool:
	var changed: bool = false
	var small: int = HulkOffer.window(now, def.small_window_seconds)
	if small > profile.offer_window:
		profile.offer_window = small
		profile.send_summons_away()
		changed = true
	var event: int = HulkOffer.window(now, def.event_window_seconds)
	if event > profile.event_window:
		profile.event_window = event
		profile.event_level = profile.ritual_level
		changed = true
	return changed


## Seconds until the small hulks change on their own.
static func small_seconds_left(profile: Profile, def: OfferDef, now: int) -> int:
	return HulkOffer.seconds_left(now, profile.offer_window, def.small_window_seconds)


## Seconds until the event hulk leaves.
static func event_seconds_left(profile: Profile, def: OfferDef, now: int) -> int:
	return HulkOffer.seconds_left(now, profile.event_window, def.event_window_seconds)
