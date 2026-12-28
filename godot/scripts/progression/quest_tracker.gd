class_name QuestTracker
extends RefCounted
## Watches one run for the accepted side and radiant quests (Draft 51). Made
## with the launch; the raid reports kills, Main reports how it ended and what
## came home, and finish() writes the progress back in the result write (S3).
## Making it already puts the "without dying" and "in one run" progress back
## to 0 in the profile, so the launch write (S2) holds the loss: closing the
## game mid-run is a death. An objective once met stays met.

## Quests met by a kill since the caller last looked (it clears this).
var reached: Array[SideQuestDef] = []

var _run: RunFacts
var _quests: Array[SideQuestDef] = []
var _kill_quests: Array[SideQuestDef] = []
var _progress: Dictionary[String, int] = { }
var _at_launch: Dictionary[String, int] = { }


func _init(profile: Profile, accepted: Array[SideQuestDef], run: RunFacts) -> void:
	_run = run
	for quest: SideQuestDef in accepted:
		var held: int = SideQuestRules.progress(profile, quest)
		if held >= quest.objective.count:
			continue
		if quest.objective.one_run:
			held = 0
		_quests.append(quest)
		if quest.objective.kind == "kill":
			_kill_quests.append(quest)
		_progress[quest.id] = held
		_at_launch[quest.id] = held
		if quest.objective.one_run or quest.objective.without_dying:
			profile.quest_progress[quest.id] = 0


func progress_of(quest: SideQuestDef) -> int:
	return _progress.get(quest.id, 0)


## This run's unmet quests: the ones this hulk can move on, or the others.
func quests(here: bool) -> Array[SideQuestDef]:
	return _quests.filter(
		func(quest: SideQuestDef) -> bool:
			return quest.objective.reachable(_run) == here,
	)


## One enemy died. `gun` is the weapon (or weapon family) that killed it, ""
## for anything else.
func on_kill(enemy_id: String, threat: float, gun: String, in_horde: bool) -> void:
	for quest: SideQuestDef in _kill_quests:
		if quest.objective.counts_kill(_run, enemy_id, threat, gun, in_horde):
			_add(quest, 1)


func on_extract(threat: float, oxygen_left: float, loot: int) -> void:
	for quest: SideQuestDef in _quests:
		if quest.objective.counts_extract(_run, threat, oxygen_left, loot):
			_add(quest, 1)


## An unmet quest of this run counts `def` when it is brought home.
func wants_item(def: ItemDef) -> bool:
	for quest: SideQuestDef in _quests:
		if quest.objective.counts_item(def) and _progress[quest.id] < quest.objective.count:
			return true
	return false


## The slots kept on the pod screen reached the mothership.
func on_brought_home(kept: Array[PodSlot], catalog: ItemCatalog) -> void:
	for slot: PodSlot in kept:
		var def: ItemDef = catalog.item(slot.item_id)
		for quest: SideQuestDef in _quests:
			if quest.objective.counts_item(def):
				_add(quest, slot.count)


## Writes the progress into `profile`. A death (or a quit) loses the progress
## of an unmet "without dying" quest; an unmet "in one run" quest always does.
func finish(profile: Profile, extracted: bool) -> void:
	for quest: SideQuestDef in _quests:
		profile.quest_progress[quest.id] = _kept(quest, extracted)


## "CLOSE WORK 12/30" for each quest this run moved, for the run end panel.
func summary(extracted: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	for quest: SideQuestDef in _quests:
		var held: int = _kept(quest, extracted)
		if held > _at_launch[quest.id]:
			lines.append("%s %d/%d" % [quest.name.to_upper(), held, quest.objective.count])
	return lines


## [quest name, "+4"] for each quest this run moved, for the receipt.
func moved(extracted: bool) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for quest: SideQuestDef in _quests:
		var gained: int = _kept(quest, extracted) - _at_launch[quest.id]
		if gained > 0:
			rows.append(PackedStringArray([quest.name, "+%d" % gained]))
	return rows


## The progress that outlives the run.
func _kept(quest: SideQuestDef, extracted: bool) -> int:
	var held: int = _progress[quest.id]
	var lost: bool = quest.objective.one_run or (quest.objective.without_dying and not extracted)
	return 0 if lost and held < quest.objective.count else held


func _add(quest: SideQuestDef, amount: int) -> void:
	var before: int = _progress[quest.id]
	_progress[quest.id] = mini(before + amount, quest.objective.count)
	if before < quest.objective.count and _progress[quest.id] >= quest.objective.count:
		reached.append(quest)
