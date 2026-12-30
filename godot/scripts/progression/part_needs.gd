class_name PartNeeds
extends RefCounted
## How many of each crafting part to hold on to (Drafts 64 and 70), and from that
## how many are spare: enough for every recipe you know, every upgrade in an open
## tier, everything you track and a new copy of each piece in the fabricator. Parts
## only: guns, gear, mods and monster parts are never called spare. Pure.

var _catalog: ItemCatalog
## Part id -> how many everything that wants it now takes together.
var _now: Dictionary[String, int] = { }
## Part id -> the most that any one recipe or upgrade still to come asks for.
var _largest: Dictionary[String, int] = { }


static func of(profile: Profile, catalog: ItemCatalog, content: ProgressionContent) -> PartNeeds:
	var made := PartNeeds.new()
	made._catalog = catalog
	for tree: TreeDef in content.trees:
		var open: int = SideQuestRules.open_tier(profile, content, tree.npc)
		for node: UpgradeNode in tree.nodes:
			if profile.unlocks.has(node.id):
				continue
			made._keep(node.parts)
			if node.tier <= open or profile.tracked.has(node.id):
				made._want(node.parts)
	# A recipe that is tracked is one you know, so it is counted here.
	for item: ItemDef in BenchRules.craftable(profile, catalog):
		made._want(item.recipe)
	for piece: PodSlot in profile.rack:
		if piece != null:
			made._want(catalog.item(piece.item_id).recipe)
	for item: ItemDef in catalog.items.values():
		made._keep(item.recipe)
	return made


func _want(parts: Dictionary) -> void:
	for id: String in parts:
		_now[id] = int(_now.get(id, 0)) + int(parts[id])


func _keep(parts: Dictionary) -> void:
	for id: String in parts:
		_largest[id] = maxi(_largest.get(id, 0), int(parts[id]))


## How many of a part to hold on to: enough for everything that wants it now,
## and never fewer than the largest single thing still ahead asks for.
func keep(item_id: String) -> int:
	return maxi(_now.get(item_id, 0), _largest.get(item_id, 0))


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


func _is_part(item_id: String) -> bool:
	var item: ItemDef = _catalog.item(item_id)
	return item != null and item.kind == "component"
