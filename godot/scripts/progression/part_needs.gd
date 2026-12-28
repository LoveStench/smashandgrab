class_name PartNeeds
extends RefCounted
## What a crafting part is for (Draft 64): the recipes you know and
## the next upgrade each NPC sells and what you track (Draft 67), and from that
## how many are spare. Parts only:
## guns, gear, mods and monster parts are never called spare. Pure.


class Need:
	extends RefCounted
	var name: String = ""
	var count: int = 0


const SHOWN := 2

var _catalog: ItemCatalog
## Item id -> what wants it now.
var _needs: Dictionary[String, Array] = { }
## Item id -> the most that any one recipe or upgrade still to come asks for.
var _largest: Dictionary[String, int] = { }
## Accepted quests not met yet.
var _quests: Array[SideQuestDef] = []


static func of(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> PartNeeds:
	var made := PartNeeds.new()
	made._catalog = catalog
	for tree: TreeDef in content.trees:
		var next: UpgradeNode = UpgradeRules.next_node(profile, tree)
		if next != null:
			made._want(next.name, next.parts)
		for node: UpgradeNode in tree.nodes:
			if not profile.unlocks.has(node.id):
				made._keep(node.parts)
	for item: ItemDef in BenchRules.craftable(profile, catalog):
		made._want(item.name, item.recipe)
	for item: ItemDef in catalog.items.values():
		made._keep(item.recipe)
	made._want_tracked(Tracking.of(profile, catalog, content), profile)
	for quest: SideQuestDef in SideQuestRules.accepted(profile, content):
		if not SideQuestRules.is_ready(profile, quest):
			made._quests.append(quest)
	return made


## What is tracked is named first. A known recipe and the next upgrade are in
## the list already; an upgrade further on is added.
func _want_tracked(tracked: Tracking, profile: Profile) -> void:
	if tracked == null:
		return
	if tracked.node != null and UpgradeRules.next_node(profile, tracked.tree) != tracked.node:
		_want(tracked.node.name, tracked.parts)
	for part: String in tracked.parts:
		var wants: Array = _needs[part]
		for k: int in wants.size():
			if (wants[k] as Need).name == tracked.title:
				wants.push_front(wants.pop_at(k))
				break


func _want(name: String, parts: Dictionary) -> void:
	for id: String in parts:
		var need := Need.new()
		need.name = name.get_slice(":", 0)
		need.count = int(parts[id])
		if not _needs.has(id):
			_needs[id] = []
		_needs[id].append(need)


func _keep(parts: Dictionary) -> void:
	for id: String in parts:
		_largest[id] = maxi(_largest.get(id, 0), int(parts[id]))


## How many of a part to hold on to: enough for everything that wants it now,
## and never fewer than the largest single thing still ahead asks for.
func keep(item_id: String) -> int:
	var total: int = 0
	for need: Need in _needs.get(item_id, []):
		total += need.count
	return maxi(total, _largest.get(item_id, 0))


## Part id -> how many of them nothing needs.
func spares(stash: Stash) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = { }
	for slot: PodSlot in stash.slots:
		if found.has(slot.item_id) or not _is_part(slot.item_id):
			continue
		var over: int = stash.count_of(slot.item_id) - keep(slot.item_id)
		if over > 0:
			found[slot.item_id] = over
	return found


## The quests that bringing one home counts for, or "" for none. Any item.
func quest_line(item_id: String) -> String:
	var names := PackedStringArray()
	for quest: SideQuestDef in _quests:
		if quest.objective.counts_item(_catalog.item(item_id)):
			names.append(quest.name)
	return "" if names.is_empty() else "Counts for %s if it gets home." % ", ".join(names)


## "For Shotgun x1, Pod 20 slots x2, 3 more." or "" for anything that is not a
## part. `shown` is how many to name.
func line(item_id: String, shown: int = SHOWN) -> String:
	if not _is_part(item_id):
		return ""
	var wants: Array = _needs.get(item_id, [])
	if wants.is_empty():
		return "Nothing you can build needs it yet."
	var words := PackedStringArray()
	for need: Need in wants.slice(0, shown):
		words.append("%s x%d" % [need.name, need.count])
	if wants.size() > shown:
		words.append("%d more" % (wants.size() - shown))
	return "For %s." % ", ".join(words)


func _is_part(item_id: String) -> bool:
	var item: ItemDef = _catalog.item(item_id)
	return item != null and item.kind == "component"
