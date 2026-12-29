class_name HowlerBehaviour
extends RefCounted
## The howler (Draft 80): it runs from the player until it is flee_range away,
## then turns and stands. While it is awake and on screen its scream charges
## (paused off screen). At scream_charge it screams: the caller calls a wave and
## wakes nests within scream_radius. Then it rests for scream_rest. The charge is
## shown as ripples and force lines (HowlerView); a rising sound starts at
## CHARGE_CUE_AT. Uses SwarmSim's ability_timer (charge seconds; below 0 it
## rests), ability_flags, fleeing and holding.

const CHARGE_CUE_AT := 0.6
const FLAG_CUED := 1
## It stops running this many times flee_range away, so it does not dither.
const FAR_ENOUGH := 1.3

var screams := PackedVector2Array()
var scream_types := PackedByteArray()
var charges := PackedVector2Array()


func step(swarm: SwarmSim, delta: float, view: Rect2, player_pos: Vector2 = Vector2.INF) -> void:
	for i: int in swarm.members("howl"):
		var def: EnemyDef = swarm.def_of(i)
		if swarm.awake[i] == 0:
			continue
		_keep_away(swarm, i, def, player_pos)
		if swarm.ability_timer[i] < 0.0:
			swarm.ability_timer[i] = minf(swarm.ability_timer[i] + delta, 0.0)
			continue
		if not view.has_point(swarm.positions[i]):
			continue
		swarm.ability_timer[i] += delta
		var fraction: float = swarm.ability_timer[i] / def.scream_charge
		if fraction >= CHARGE_CUE_AT and swarm.ability_flags[i] & FLAG_CUED == 0:
			swarm.ability_flags[i] |= FLAG_CUED
			charges.append(swarm.positions[i])
		if fraction >= 1.0:
			swarm.ability_timer[i] = -def.scream_rest
			swarm.ability_flags[i] = 0
			screams.append(swarm.positions[i])
			scream_types.append(swarm.types[i])


func _keep_away(swarm: SwarmSim, i: int, def: EnemyDef, player_pos: Vector2) -> void:
	var distance: float = swarm.positions[i].distance_to(player_pos)
	var enough: float = def.flee_range * (FAR_ENOUGH if swarm.fleeing[i] == 1 else 1.0)
	swarm.fleeing[i] = 1 if distance < enough else 0
	swarm.holding[i] = 1 - swarm.fleeing[i]


## Scream charge of enemy i, 0-1 (0 while it rests, and for non-howlers).
static func charge_of(swarm: SwarmSim, i: int) -> float:
	var def: EnemyDef = swarm.def_of(i)
	if def.behaviour != "howl":
		return 0.0
	return clampf(swarm.ability_timer[i] / def.scream_charge, 0.0, 1.0)


func clear_events() -> void:
	screams.clear()
	scream_types.clear()
	charges.clear()
