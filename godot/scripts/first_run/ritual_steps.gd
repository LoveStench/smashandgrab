class_name RitualSteps
extends RefCounted
## What is true about the first Minor and the first Major ritual, for the lessons
## whose `when` starts with "rite:" (Draft 107). ShipGuide asks.


static func holds(when: String, screen: MothershipScreen) -> bool:
	match when:
		"minor_full":
			return _is_laid(screen, AltarState.Mode.MINOR, HulkSummon.MINOR)
		"major_ready":
			return screen.altar() == null and _can_do_first_major(screen)
		"major_tab":
			return (
				screen.altar() != null and screen.altar().state.mode == AltarState.Mode.MINOR
				and _can_do_first_major(screen)
			)
		"major_lay":
			return (
				screen.altar() != null and screen.altar().state.mode == AltarState.Mode.MAJOR
				and screen.altar().can_fill() and _can_do_first_major(screen)
			)
		"major_full":
			return _is_laid(screen, AltarState.Mode.MAJOR, HulkSummon.MAJOR)
		"called_minor":
			return RitualMission.held_by(screen.profile) == HulkSummon.MINOR
		"called_major":
			return RitualMission.held_by(screen.profile) == HulkSummon.MAJOR
	return false


## The parts lie there for a ritual she asked for.
static func _is_laid(screen: MothershipScreen, mode: AltarState.Mode, by: String) -> bool:
	if screen.altar() == null or not RitualMission.is_wanted(screen.profile, screen.progression, by):
		return false
	var state: AltarState = screen.altar().state
	return state.mode == mode and state.is_full()


static func _can_do_first_major(screen: MothershipScreen) -> bool:
	return (
		screen.profile.ritual_level == 0
		and RitualRules.can_pay_major(
			screen.profile,
			screen.ritual_def,
			screen.catalog,
			screen.progression,
		)
	)
