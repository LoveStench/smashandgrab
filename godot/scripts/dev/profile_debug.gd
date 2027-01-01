class_name ProfileDebug
extends RefCounted
## Debug changes to a profile (F9 on the mothership), scene-free: set up a
## ready-made state, move quests on, add items, and snapshot the whole profile.

const QUEST_ORDER: Array[String] = [QuestRules.AVAILABLE, QuestRules.ACTIVE, QuestRules.DONE]


## Turns `profile` into the `preset` (its save slot and offer seed stay).
static func apply_preset(
	profile: Profile,
	preset: DevProfileDef,
	catalog: ItemCatalog,
	progression: ProgressionContent = null,
) -> void:
	_clear_progress(profile, progression)
	set_ritual_level(profile, preset.ritual_level)
	if preset.all_upgrades and progression != null:
		_own_everything(profile, progression, catalog)
	for id: String in preset.upgrades:
		profile.unlocks[id] = 1
	profile.stash.clear()
	profile.claims.clear()
	profile.bit_pool.bits = preset.bits
	profile.guns = [null, null]
	profile.gear = _pieces(profile, preset.gear, preset.gear_lines, catalog)
	profile.rack = Profile.bare()
	if preset.rack:
		_rack_the_worn(profile)
	if not preset.gun.is_empty():
		profile.guns[0] = PodSlot.make(profile.take_uid(), preset.gun, 1)
	if not preset.gun.is_empty() and not preset.second_gun.is_empty():
		profile.guns[1] = PodSlot.make(profile.take_uid(), preset.second_gun, 1)
	for item_id: String in preset.items:
		add_item(profile, item_id, int(preset.items[item_id]), catalog)
	for quest_id: String in preset.quests:
		profile.quests[quest_id] = str(preset.quests[quest_id])


## A piece for each worn place, with `lines` at the top grade or rolled ones.
static func _pieces(
	profile: Profile,
	ids: Array,
	lines: Array,
	catalog: ItemCatalog,
) -> Array[PodSlot]:
	var places: Array[PodSlot] = Profile.bare()
	for k: int in ids.size():
		var piece: PodSlot = PodSlot.make(profile.take_uid(), str(ids[k]), 1)
		if k < lines.size():
			piece.buffs = PackedStringArray(lines[k])
			piece.grades.resize(piece.buffs.size())
			piece.grades.fill(GearRules.GRADES - 1)
		GearRolls.fill([piece], catalog, profile.offer_seed)
		places[k] = piece
	return places


## Puts what is worn in the fabricator, and copies of it on you.
static func _rack_the_worn(profile: Profile) -> void:
	for k: int in profile.gear.size():
		if profile.gear[k] == null:
			continue
		profile.rack[k] = profile.gear[k]
		profile.gear[k] = profile.rack[k].copy()
		profile.gear[k].uid = profile.take_uid()
		profile.gear[k].is_copy = true


## A new game with the first run's lessons on, in the same slot.
static func start_first_run(
	profile: Profile,
	catalog: ItemCatalog,
	progression: ProgressionContent,
) -> void:
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.id == "fresh":
			apply_preset(profile, preset, catalog, progression)
	profile.last_kit = null
	profile.runs = 0
	profile.extracted = 0
	profile.died = 0
	FirstRun.begin(profile, true)


## Upgrades, learned blueprints and side quests back to a new game's.
static func _clear_progress(profile: Profile, progression: ProgressionContent) -> void:
	for id: String in profile.quests.keys():
		if id.begins_with(RadiantDef.ID_PREFIX):
			profile.quests.erase(id)
	if progression != null:
		for quest: SideQuestDef in progression.side_quests:
			profile.quests.erase(quest.id)
	profile.lessons_on = false
	profile.umbra_here = true
	profile.crew_round = false
	profile.crew.clear()
	profile.crew_home = 0
	profile.unlocks.clear()
	profile.quest_progress.clear()
	profile.radiant_done.clear()
	profile.radiant_level.clear()
	profile.shop_lots.clear()


## The ritual level, as if the rituals had been done long ago.
static func set_ritual_level(profile: Profile, level: int) -> void:
	profile.ritual_level = maxi(level, 0)
	profile.event_level = profile.ritual_level
	profile.part_misses = 0
	profile.clear_summons()


static func _own_everything(
	profile: Profile,
	progression: ProgressionContent,
	catalog: ItemCatalog,
) -> void:
	for tree: TreeDef in progression.trees:
		for node: UpgradeNode in tree.nodes:
			profile.unlocks[node.id] = 1
	for quest: SideQuestDef in progression.side_quests:
		profile.quests[quest.id] = QuestRules.DONE
	for item: ItemDef in catalog.items.values():
		if item.kind == "blueprint":
			profile.unlocks[BenchRules.PREFIX + item.id] = 1


## Meets every accepted side and radiant quest, ready to hand in. Returns how
## many there were.
static func meet_quests(profile: Profile, progression: ProgressionContent) -> int:
	var accepted: Array[SideQuestDef] = SideQuestRules.accepted(profile, progression)
	for quest: SideQuestDef in accepted:
		profile.quest_progress[quest.id] = quest.objective.count
	return accepted.size()


## Adds `amount` of an item to the stash in full stacks (past capacity too).
static func add_item(profile: Profile, item_id: String, amount: int, catalog: ItemCatalog) -> void:
	var slots: Array[PodSlot] = PodRules.slots_for({ item_id: amount }, catalog)
	for slot: PodSlot in slots:
		slot.uid = profile.take_uid()
	GearRolls.fill(slots, catalog, profile.offer_seed)
	profile.stash.store(slots)


## Adds `amount` of every item of `kind` ("weapon", "component").
static func add_kind(profile: Profile, kind: String, amount: int, catalog: ItemCatalog) -> void:
	for item_id: String in catalog.items:
		if catalog.item(item_id).kind == kind:
			add_item(profile, item_id, amount, catalog)
	BenchRules.learn_from(profile, profile.stash.slots, catalog)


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
