class_name Tracking
extends RefCounted
## One thing the player follows (Drafts 67 and 70): a recipe, an upgrade or a
## quest, what it needs, what is still short, and whether it can be finished now.
## The save holds only ids (Profile.tracked): a craftable item's, an upgrade
## node's or a quest's, which are never the same. TrackList has them all. Pure.

var id: String = ""
var title: String = ""
## Part id -> how many it takes; empty for a quest.
var parts: Dictionary = { }
## What an upgrade costs besides its parts; 0 for the others.
var bits: int = 0
## One of these is set: the thing to craft, the upgrade and the tree it is on, a
## side quest, or a story quest.
var item: ItemDef
var node: UpgradeNode
var tree: TreeDef
var side: SideQuestDef
var story: QuestDef


## The recipe, upgrade or accepted quest `wanted`, or null if it is not known,
## already owned or not yours.
static func about(
	wanted: String,
	profile: Profile,
	catalog: ItemCatalog,
	content: ProgressionContent,
	stories: Dictionary[String, QuestDef] = { },
) -> Tracking:
	if wanted.is_empty():
		return null
	var made := Tracking.new()
	made.id = wanted
	var known: bool = (
		made._is_recipe_of(catalog.item(wanted), profile, catalog)
		or made._is_upgrade(profile, content) or made._is_quest(profile, content, stories)
	)
	return made if known else null


func _is_recipe_of(found: ItemDef, profile: Profile, catalog: ItemCatalog) -> bool:
	if found == null or found.recipe.is_empty():
		return false
	if not BenchRules.knows(profile, found.blueprint, catalog):
		return false
	item = found
	title = found.name
	parts = found.recipe
	return true


func _is_upgrade(profile: Profile, content: ProgressionContent) -> bool:
	for each: TreeDef in content.trees:
		for step: UpgradeNode in each.nodes:
			if step.id == id and not profile.unlocks.has(id):
				tree = each
				node = step
				title = UpgradeLook.name_of(step)
				parts = step.parts
				bits = step.bits
				return true
	return false


func _is_quest(
	profile: Profile,
	content: ProgressionContent,
	stories: Dictionary[String, QuestDef],
) -> bool:
	if stories.has(id) and QuestRules.is_open(profile, stories[id]):
		story = stories[id]
		title = story.name
		return true
	for quest: SideQuestDef in SideQuestRules.accepted(profile, content):
		if quest.id == id:
			side = quest
			title = quest.name
			return true
	return false


## Tracks `wanted` as well, or stops if it is tracked already. True if it is
## tracked after.
static func toggle(profile: Profile, wanted: String) -> bool:
	if profile.tracked.has(wanted):
		profile.tracked.erase(wanted)
		return false
	profile.tracked.append(wanted)
	return true


## Forgets `made_id` once it is crafted, bought or handed in. True if it was
## tracked.
static func done(profile: Profile, made_id: String) -> bool:
	var was: bool = profile.tracked.has(made_id)
	profile.tracked.erase(made_id)
	return was


func is_recipe() -> bool:
	return item != null


func is_quest() -> bool:
	return side != null or story != null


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


## Everything is there: it can be crafted (the bench is open), bought (its tier
## is open and the bits are there) or handed in.
func is_ready(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> bool:
	if item != null:
		return BenchRules.is_open(profile, content) and BenchRules.can_craft(profile, item, catalog)
	if side != null:
		return SideQuestRules.is_ready(profile, side)
	if story != null:
		return QuestRules.can_hand_in(profile, story)
	return UpgradeRules.verdict(profile, content, tree, node) == UpgradeRules.Verdict.OK


## How far it is, as [have, need]: what a quest counts, else the parts in hand,
## and once those are all there the bits.
func so_far(profile: Profile) -> Vector2i:
	if side != null:
		return Vector2i(SideQuestRules.progress(profile, side), side.objective.count)
	if story != null:
		return Vector2i(mini(profile.stash.count_of(story.item), 1), 1)
	var have: int = 0
	var need: int = 0
	for part: String in parts:
		need += int(parts[part])
		have += mini(profile.stash.count_of(part), int(parts[part]))
	if have >= need and bits > 0:
		return Vector2i(mini(profile.bit_pool.bits, bits), bits)
	return Vector2i(have, need)


## How close it is, 0 to 1, with the parts and the bits counting alike.
func share(profile: Profile) -> float:
	var far: Vector2i = so_far(profile)
	var done_share: float = float(far.x) / maxf(far.y, 1.0)
	if bits <= 0:
		return done_share
	var paid: float = minf(float(profile.bit_pool.bits) / bits, 1.0)
	return (1.0 if has_parts(profile.stash) else done_share) * 0.5 + paid * 0.5
