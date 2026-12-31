class_name RitualMission
extends RefCounted
## Mother Umbra's bounties to go to a hulk you called (Draft 107). Doing the ritual
## takes the bounty, and the hulk is held: no clock sends it away and the cannon
## fires at nothing else until you launch at it. Launching is all she asks, dead or
## alive, so it can never block. Pure.


## Her bounty now asks you to launch at what a `by` ritual called, taken or not,
## and you have not.
static func is_wanted(profile: Profile, content: ProgressionContent, by: String) -> bool:
	var quest: SideQuestDef = _quest(profile, content)
	return quest != null and _by(quest.objective) == by


## A `by` ritual was done and hulk `index` (0-2) is the one it was for: takes the
## bounty and holds that hulk, in place of any held before. False if she did not ask.
static func begin(profile: Profile, content: ProgressionContent, by: String, index: int) -> bool:
	if not is_wanted(profile, content, by) or profile.summons[index] == null:
		return false
	SideQuestRules.accept(profile, _quest(profile, content))
	release(profile)
	profile.summons[index].held = true
	return true


## The small hulk (0-2) that is held, or -1.
static func held(profile: Profile) -> int:
	for k: int in profile.summons.size():
		if profile.summons[k] != null and profile.summons[k].held:
			return k
	return -1


## The kind of ritual that called the held hulk, or "".
static func held_by(profile: Profile) -> String:
	var index: int = held(profile)
	return profile.summons[index].by if index >= 0 else ""


## Lets the held hulk go: it stays until the clock's next turn, like any other.
static func release(profile: Profile) -> void:
	for summon: HulkSummon in profile.summons:
		if summon != null:
			summon.held = false


## After a launch: lets the hulk go once the bounty is met.
static func settle(profile: Profile, content: ProgressionContent) -> void:
	if _quest(profile, content) == null:
		release(profile)


## Her unmet bounty about a launch, or null.
static func _quest(profile: Profile, content: ProgressionContent) -> SideQuestDef:
	var quest: SideQuestDef = SideQuestRules.current(profile, content, RitualDef.KEEPER)
	if quest == null or quest.objective.kind != "launch":
		return null
	return null if SideQuestRules.is_ready(profile, quest) else quest


## One that names no ritual but asks for a ritual level is about a Major.
static func _by(objective: ObjectiveDef) -> String:
	if not objective.called_by.is_empty():
		return objective.called_by
	return HulkSummon.MAJOR if objective.min_ritual_level > 0 else ""
