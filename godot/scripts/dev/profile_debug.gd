class_name ProfileDebug
extends RefCounted
## Debug changes to a profile (F9 on the mothership), scene-free: set up a
## ready-made state, move quests on, add items, and snapshot the whole profile.

const QUEST_ORDER: Array[String] = [QuestRules.AVAILABLE, QuestRules.ACTIVE, QuestRules.DONE]


## Turns `profile` into the `preset` (its save slot and offer seed stay).
static func apply_preset(profile: Profile, preset: DevProfileDef, catalog: ItemCatalog) -> void:
	profile.stash.clear()
	profile.claims.clear()
	profile.bit_pool.bits = preset.bits
	profile.entries_finished = preset.entries_finished
	profile.guns = [null, null]
	if not preset.gun.is_empty():
		profile.guns[0] = PodSlot.make(profile.take_uid(), preset.gun, 1)
	if not preset.gun.is_empty() and not preset.second_gun.is_empty():
		profile.guns[1] = PodSlot.make(profile.take_uid(), preset.second_gun, 1)
	for item_id: String in preset.items:
		add_item(profile, item_id, int(preset.items[item_id]), catalog)
	for quest_id: String in preset.quests:
		profile.quests[quest_id] = str(preset.quests[quest_id])


## Adds `amount` of an item to the stash in full stacks (past capacity too).
static func add_item(profile: Profile, item_id: String, amount: int, catalog: ItemCatalog) -> void:
	var slots: Array[PodSlot] = PodRules.slots_for({ item_id: amount }, catalog)
	for slot: PodSlot in slots:
		slot.uid = profile.take_uid()
	profile.stash.store(slots)


## Adds `amount` of every item of `kind` ("weapon", "component").
static func add_kind(profile: Profile, kind: String, amount: int, catalog: ItemCatalog) -> void:
	for item_id: String in catalog.items:
		if catalog.item(item_id).kind == kind:
			add_item(profile, item_id, amount, catalog)


## Moves a quest to its next state: available, active, done, then round again.
static func step_quest(profile: Profile, quest: QuestDef) -> String:
	var now: int = QUEST_ORDER.find(QuestRules.state_of(profile, quest))
	var next: String = QUEST_ORDER[(now + 1) % QUEST_ORDER.size()]
	profile.quests[quest.id] = next
	return next


## Writes the whole profile to `path`. False if it cannot be written.
static func save_state(profile: Profile, path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(SaveCodec.encode(profile)))
	file.close()
	return true


## The profile saved at `path`, put in save slot `slot`; null if there is none
## or it cannot be read.
static func load_state(path: String, slot: int, catalog: ItemCatalog) -> Profile:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return null
	var loaded: Profile = SaveCodec.new(catalog).decode(data)
	if loaded != null:
		loaded.slot = slot
	return loaded
