class_name BenchRules
extends RefCounted
## Mabel's bench (Draft 51): a few plain recipes are known from the start; learning uses a blueprint up and is kept for good;
## crafting costs the full recipe every time, at once, with no bits. A crafted
## gun goes to the stash, or the claim queue when the stash is full. Each is
## one change to the profile; the caller autosaves after.

## Learned blueprints sit among the unlocks as "learned:<blueprint id>", so an
## unlock is never an item id.
const PREFIX := "learned:"


## Nothing can be learned or crafted before Mabel's bench is bought.
static func is_open(profile: Profile, content: ProgressionContent) -> bool:
	return Upgrades.of(profile, content).has("bench")


static func is_learned(profile: Profile, blueprint_id: String) -> bool:
	return profile.unlocks.has(PREFIX + blueprint_id)


## True if the player can craft from it: learned, or one everyone knows from the
## start (Draft 60).
static func knows(profile: Profile, blueprint_id: String, catalog: ItemCatalog) -> bool:
	return catalog.known.has(blueprint_id) or is_learned(profile, blueprint_id)


## Ids of every blueprint known, learned or not, sorted.
static func known_ids(profile: Profile, catalog: ItemCatalog) -> PackedStringArray:
	var ids: PackedStringArray = catalog.known.duplicate()
	for id: String in learned_ids(profile):
		if not ids.has(id):
			ids.append(id)
	ids.sort()
	return ids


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
		if not knows(profile, def.id, catalog) and not ids.has(def.id):
			ids.append(def.id)
	return ids


static func learn(profile: Profile, blueprint_id: String, catalog: ItemCatalog) -> bool:
	if not learnable(profile, catalog).has(blueprint_id):
		return false
	profile.stash.take(blueprint_id, 1)
	profile.unlocks[PREFIX + blueprint_id] = 1
	return true


## Bringing home a part torn off a creature shows Mabel what it can be made into: every
## blueprint that takes it is learned. Returns the new ones.
static func learn_from(
	profile: Profile,
	kept: Array[PodSlot],
	catalog: ItemCatalog,
) -> PackedStringArray:
	var learned := PackedStringArray()
	for slot: PodSlot in kept:
		if not catalog.trophies.has(slot.item_id):
			continue
		for made: ItemDef in catalog.items.values():
			if made.recipe.has(slot.item_id) and not knows(profile, made.blueprint, catalog):
				profile.unlocks[PREFIX + made.blueprint] = 1
				learned.append(made.blueprint)
	return learned


## The items the known blueprints craft, by blueprint order.
static func craftable(profile: Profile, catalog: ItemCatalog) -> Array[ItemDef]:
	var found: Array[ItemDef] = []
	for id: String in known_ids(profile, catalog):
		var blueprint: ItemDef = catalog.item(id)
		var made: ItemDef = catalog.item(blueprint.unlocks) if blueprint != null else null
		if made != null:
			found.append(made)
	return found


static func can_craft(profile: Profile, item: ItemDef, catalog: ItemCatalog) -> bool:
	return (
		item != null and not item.recipe.is_empty()
		and knows(profile, item.blueprint, catalog) and profile.stash.has_all(item.recipe)
	)


## Crafts one. False, and no change, unless can_craft.
static func craft(profile: Profile, item: ItemDef, catalog: ItemCatalog) -> bool:
	if not can_craft(profile, item, catalog):
		return false
	profile.stash.take_all(item.recipe)
	QuestRules.give_items(profile, { item.id: 1 }, catalog)
	return true
