class_name GameFlow
extends RefCounted
## The game's screens in order (Stage 5 plan, step 2): title, mothership,
## the entry (Draft 50: the launch, ramming the hulk between LAUNCH and the raid), raid,
## then the pod screen after an extraction (a death goes straight home),
## then the mothership again. Pure: Main shows the screen for each
## state and calls a transition when that screen is done. A transition that
## does not apply in the current state is refused and changes nothing.

signal changed(state: State)

enum State {
	TITLE,
	MOTHERSHIP,
	ENTRY,
	RAID,
	POD,
}

var state: State = State.TITLE
## The last raid's result (null before the first raid).
var last_result: RaidResult


## Starts at the title, or at the mothership while there is no title screen
## (a dev session).
func start(with_title: bool) -> void:
	_go(State.TITLE if with_title else State.MOTHERSHIP)


## Title: a slot was continued or a new game made.
func enter_mothership() -> bool:
	return _move(State.TITLE, State.MOTHERSHIP)


## Mothership: launch, through the entry (`through_entry`) or straight into
## the raid (tests and probes).
func launch(through_entry: bool = false) -> bool:
	return _move(State.MOTHERSHIP, State.ENTRY if through_entry else State.RAID)


## Entry over (finished, skipped or quit from its pause menu): the raid.
func entry_finished() -> bool:
	return _move(State.ENTRY, State.RAID)


## Raid over: an extraction goes to the pod screen, a death home.
func raid_finished(result: RaidResult) -> bool:
	if state != State.RAID or result == null:
		return false
	last_result = result
	_go(State.POD if result.extracted() else State.MOTHERSHIP)
	return true


## Pod screen: LAUNCH takes what was kept home.
func pod_launched() -> bool:
	return _move(State.POD, State.MOTHERSHIP)


## Mothership: back to the title (saves already written).
func quit_to_title() -> bool:
	return _move(State.MOTHERSHIP, State.TITLE)


func _move(from_state: State, to_state: State) -> bool:
	if state != from_state:
		return false
	_go(to_state)
	return true


func _go(to_state: State) -> void:
	state = to_state
	changed.emit(state)
