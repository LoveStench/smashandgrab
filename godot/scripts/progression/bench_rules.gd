class_name BenchRules
extends RefCounted
## Mabel's bench (Draft 51): learning uses a blueprint up and is kept for good;
## crafting costs the full recipe every time, at once, with no bits. A crafted
## gun goes to the stash, or the claim queue when the stash is full. Each is
## one change to the profile; the caller autosaves after.

## Learned blueprints sit among the unlocks as "learned:<blueprint id>", so an
## unlock is never an item id.
const PREFIX := "learned:"


static func is_learned(profile: Profile, blueprint_id: String) -> bool:
	return profile.unlocks.has(PREFIX + blueprint_id)


## Ids of the blueprints learned, sorted.
static func learned_ids(profile: Profile) -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in profile.unlocks:
		if id.begins_with(PREFIX):
			ids.append(id.trim_prefix(PREFIX))
	ids.sort()
	return ids


## Blueprints in the stash not learned yet, each once, in stash order.
static func learnable(profile: Profile, catalog: ItemCatalog) -> PackedStringArray:
	var ids := PackedStringArray()
	for slot: PodSlot in profile.stash.slots:
		var def: ItemDef = catalog.item(slot.item_id)
		if def == null or def.kind != "blueprint":
			continue
		if not is_learned(profile, def.id) and not ids.has(def.id):
			ids.append(def.id)
	return ids


static func learn(profile: Profile, blueprint_id: String, catalog: ItemCatalog) -> bool:
	if not learnable(profile, catalog).has(blueprint_id):
		return false
	profile.stash.take(blueprint_id, 1)
	profile.unlocks[PREFIX + blueprint_id] = 1
	return true


## The items the learned blueprints craft, by blueprint order.
static func craftable(profile: Profile, catalog: ItemCatalog) -> Array[ItemDef]:
	var found: Array[ItemDef] = []
	for id: String in learned_ids(profile):
		var blueprint: ItemDef = catalog.item(id)
		var made: ItemDef = catalog.item(blueprint.unlocks) if blueprint != null else null
		if made != null:
			found.append(made)
	return found


static func can_craft(profile: Profile, item: ItemDef) -> bool:
	return (
		item != null and not item.recipe.is_empty()
		and is_learned(profile, item.blueprint) and profile.stash.has_all(item.recipe)
	)


## Crafts one. False, and no change, unless can_craft.
static func craft(profile: Profile, item: ItemDef, catalog: ItemCatalog) -> bool:
	if not can_craft(profile, item):
		return false
	profile.stash.take_all(item.recipe)
	QuestRules.give_items(profile, { item.id: 1 }, catalog)
	return true
