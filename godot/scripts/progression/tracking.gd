class_name Tracking
extends RefCounted
## The one recipe or upgrade the player is saving up for (Draft 67): what it
## needs, what is still short, and whether it can be made now. The save holds
## only its id (Profile.tracked): a craftable item's or an upgrade node's, which
## are never the same. Pure.

var id: String = ""
var title: String = ""
## Part id -> how many it takes.
var parts: Dictionary = { }
## What an upgrade costs besides its parts; 0 for a recipe.
var bits: int = 0
## One of these is set: the thing to craft, or the upgrade and the tree it is on.
var item: ItemDef
var node: UpgradeNode
var tree: TreeDef


## What `profile` tracks, or null: nothing, or something no longer to be had.
static func of(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> Tracking:
	return about(profile.tracked, profile, catalog, content)


## The recipe or upgrade `wanted`, or null if it is not known or already owned.
static func about(
	wanted: String,
	profile: Profile,
	catalog: ItemCatalog,
	content: ProgressionContent,
) -> Tracking:
	if wanted.is_empty():
		return null
	var made := Tracking.new()
	made.id = wanted
	var found: ItemDef = catalog.item(wanted)
	if found != null:
		if found.recipe.is_empty() or not BenchRules.knows(profile, found.blueprint, catalog):
			return null
		made.item = found
		made.title = found.name
		made.parts = found.recipe
		return made
	for each: TreeDef in content.trees:
		for step: UpgradeNode in each.nodes:
			if step.id == wanted and not profile.unlocks.has(step.id):
				made.tree = each
				made.node = step
				made.title = step.name.get_slice(":", 0)
				made.parts = step.parts
				made.bits = step.bits
				return made
	return null


## Tracks `wanted`, or stops if it is what is tracked now. True if it is
## tracked after.
static func toggle(profile: Profile, wanted: String) -> bool:
	profile.tracked = "" if profile.tracked == wanted else wanted
	return not profile.tracked.is_empty()


## Forgets `made_id` once it is crafted or bought. True if it was tracked.
static func done(profile: Profile, made_id: String) -> bool:
	if profile.tracked != made_id or made_id.is_empty():
		return false
	profile.tracked = ""
	return true


func is_recipe() -> bool:
	return item != null


## Part id -> how many `stash` is short of; empty when every part is there.
func missing(stash: Stash) -> Dictionary[String, int]:
	var short: Dictionary[String, int] = { }
	for part: String in parts:
		var gap: int = int(parts[part]) - stash.count_of(part)
		if gap > 0:
			short[part] = gap
	return short


func has_parts(stash: Stash) -> bool:
	return missing(stash).is_empty()


## Everything is there: it can be crafted (Mabel's bench is open), or bought (it is the next of its
## tree, its tier is open, and the bits are there).
func is_ready(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> bool:
	if item != null:
		return BenchRules.is_open(profile, content) and BenchRules.can_craft(profile, item, catalog)
	return UpgradeRules.verdict(profile, content, tree, node) == UpgradeRules.Verdict.OK


## "2 of 4 for Shotgun": a part of it picked up, with `held` of them so far.
## "" for anything else.
func pickup_words(item_id: String, held: int) -> String:
	if not parts.has(item_id):
		return ""
	var wanted: int = int(parts[item_id])
	return "%d of %d for %s" % [mini(held, wanted), wanted, title]
