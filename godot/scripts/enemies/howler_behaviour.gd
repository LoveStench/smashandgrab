class_name HowlerBehaviour
extends RefCounted
## The howler: chases like a swarmer, and while it is awake and on screen
## its scream charges (paused off screen). At scream_charge it screams: the
## caller adds scream_threat to the thermometer and wakes nests within
## scream_radius. The charge is shown as ripples and force lines
## (HowlerView); a rising sound starts at CHARGE_CUE_AT. Uses SwarmSim's
## ability_timer (charge seconds) and ability_flags.

const CHARGE_CUE_AT := 0.6
const FLAG_CUED := 1

var screams := PackedVector2Array()
var scream_types := PackedByteArray()
var charges := PackedVector2Array()


func step(swarm: SwarmSim, delta: float, view: Rect2) -> void:
	for i: int in swarm.count:
		var def: EnemyDef = swarm.def_of(i)
		if def.behaviour != "howl" or swarm.awake[i] == 0:
			continue
		if not view.has_point(swarm.positions[i]):
			continue
		swarm.ability_timer[i] += delta
		var fraction: float = swarm.ability_timer[i] / def.scream_charge
		if fraction >= CHARGE_CUE_AT and swarm.ability_flags[i] & FLAG_CUED == 0:
			swarm.ability_flags[i] |= FLAG_CUED
			charges.append(swarm.positions[i])
		if fraction >= 1.0:
			swarm.ability_timer[i] = 0.0
			swarm.ability_flags[i] = 0
			screams.append(swarm.positions[i])
			scream_types.append(swarm.types[i])


## Scream charge of enemy i, 0-1 (0 for non-howlers).
static func charge_of(swarm: SwarmSim, i: int) -> float:
	var def: EnemyDef = swarm.def_of(i)
	if def.behaviour != "howl":
		return 0.0
	return clampf(swarm.ability_timer[i] / def.scream_charge, 0.0, 1.0)


func clear_events() -> void:
	screams.clear()
	scream_types.clear()
	charges.clear()
