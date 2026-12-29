class_name UpgradeRules
extends RefCounted
## Buying upgrades (Drafts 51 and 70): a tier opens with the category's quests,
## anything in an open tier can be bought in any order, and a node costs bits and
## components from the stash. A purchase is one change to the profile; the caller
## autosaves after.

enum Verdict {
	OK,
	OWNED,
	TIER_LOCKED,
	NO_BITS,
	NO_PARTS,
}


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
	if profile.bit_pool.bits < node.bits:
		return Verdict.NO_BITS
	return Verdict.OK if profile.stash.has_all(node.parts) else Verdict.NO_PARTS


## How many upgrades of `tree` could each be bought now.
static func buyable(profile: Profile, content: ProgressionContent, tree: TreeDef) -> int:
	var count: int = 0
	for node: UpgradeNode in tree.nodes:
		count += 1 if verdict(profile, content, tree, node) == Verdict.OK else 0
	return count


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
