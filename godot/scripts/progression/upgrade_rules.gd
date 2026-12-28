class_name UpgradeRules
extends RefCounted
## Buying upgrades (Draft 51): each tree is bought in order, a tier opens with
## the NPC's side quests, and a node costs bits and components from the stash.
## A purchase is one change to the profile; the caller autosaves after.

enum Verdict {
	OK,
	OWNED,
	NOT_NEXT,
	TIER_LOCKED,
	NO_BITS,
	NO_PARTS,
}


## The first node of `tree` not owned, or null when it is all bought.
static func next_node(profile: Profile, tree: TreeDef) -> UpgradeNode:
	for node: UpgradeNode in tree.nodes:
		if not profile.unlocks.has(node.id):
			return node
	return null


static func owned_in(profile: Profile, tree: TreeDef) -> int:
	var count: int = 0
	for node: UpgradeNode in tree.nodes:
		count += 1 if profile.unlocks.has(node.id) else 0
	return count


## Whether `node` can be bought now, and if not, the first thing in the way.
static func verdict(
	profile: Profile,
	content: ProgressionContent,
	tree: TreeDef,
	node: UpgradeNode,
) -> Verdict:
	if profile.unlocks.has(node.id):
		return Verdict.OWNED
	if node.tier > SideQuestRules.open_tier(profile, content, tree.npc):
		return Verdict.TIER_LOCKED
	if node != next_node(profile, tree):
		return Verdict.NOT_NEXT
	if profile.bit_pool.bits < node.bits:
		return Verdict.NO_BITS
	return Verdict.OK if profile.stash.has_all(node.parts) else Verdict.NO_PARTS


## Something in `tree` can be bought now (the number on the room).
static func can_buy_next(profile: Profile, content: ProgressionContent, tree: TreeDef) -> bool:
	var node: UpgradeNode = next_node(profile, tree)
	return node != null and verdict(profile, content, tree, node) == Verdict.OK


## Buys `node`: bits and parts go, the unlock is kept for good. Anything but
## OK changes nothing.
static func buy(
	profile: Profile,
	content: ProgressionContent,
	tree: TreeDef,
	node: UpgradeNode,
) -> Verdict:
	var result: Verdict = verdict(profile, content, tree, node)
	if result != Verdict.OK:
		return result
	profile.bit_pool.bits -= node.bits
	profile.stash.take_all(node.parts)
	profile.unlocks[node.id] = 1
	return Verdict.OK
