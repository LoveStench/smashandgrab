class_name ClaimRules
extends RefCounted
## The claim queue (Draft 29; Draft 32 D6): rewards and freebie guns that did
## not fit the stash wait here, and move in on their own whenever there is
## room (after a recycle or a hand-in, and on opening the mothership), oldest
## first. The caller autosaves when anything moved.


## Moves as many claims as fit into the stash, oldest first. Returns the
## claims that moved (empty when none did).
static func settle(profile: Profile) -> Array[PodSlot]:
	var moved: Array[PodSlot] = []
	while not profile.claims.is_empty() and profile.stash.free_slots() > 0:
		var claim: PodSlot = profile.claims.pop_front()
		var kept: Array[PodSlot] = [claim]
		profile.stash.store(kept)
		moved.append(claim)
	return moved
