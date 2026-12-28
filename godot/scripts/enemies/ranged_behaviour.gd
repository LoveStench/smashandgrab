class_name RangedBehaviour
extends RefCounted
## Behaviour for ranged enemies (hold_at_range, the spitter): approach on the
## ground field, stop at attack range with line of sight and fire at the
## player every fire_interval. With a windup above zero it winds up first
## (the tell); the spitter has none. Line of
## sight is rechecked every few ticks per enemy, staggered, not every frame.
## Uses SwarmSim's ability_* arrays. Events are cleared by the caller.

enum State {
	READY,
	WINDUP,
}

const LOS_EVERY := 6
const FLAG_LOS := 1
const FLAG_CHECKED := 2

## Swarm ids that a ShooterTroop commands (Draft 68): left alone here.
var drilled := PackedInt32Array()
var windups := PackedVector2Array()
var shots := PackedVector2Array()
var _tick: int = 0


func step(
	swarm: SwarmSim,
	grid: RoomGrid,
	delta: float,
	player_pos: Vector2,
	fire: EnemyShotSim,
) -> void:
	_tick += 1
	for i: int in swarm.members("hold_at_range"):
		if swarm.awake[i] == 0 or (not drilled.is_empty() and drilled.has(swarm.ids[i])):
			continue
		var def: EnemyDef = swarm.def_of(i)
		var pos: Vector2 = swarm.positions[i]
		if (i + _tick) % LOS_EVERY == 0 or swarm.ability_flags[i] & FLAG_CHECKED == 0:
			var sees: bool = grid.line_clear(pos, player_pos)
			swarm.ability_flags[i] = FLAG_CHECKED | (FLAG_LOS if sees else 0)
		var in_range: bool = pos.distance_squared_to(player_pos) <= def.attack_range * def.attack_range
		var can_fire: bool = in_range and swarm.ability_flags[i] & FLAG_LOS != 0
		_advance(swarm, i, def, delta, can_fire, player_pos, fire)


func clear_events() -> void:
	windups.clear()
	shots.clear()


func _advance(
	swarm: SwarmSim,
	i: int,
	def: EnemyDef,
	delta: float,
	can_fire: bool,
	player_pos: Vector2,
	fire: EnemyShotSim,
) -> void:
	swarm.ability_timer[i] = maxf(swarm.ability_timer[i] - delta, 0.0)
	var winding: bool = swarm.ability_state[i] == State.WINDUP
	if winding and swarm.ability_timer[i] <= 0.0:
		_fire(swarm, i, def, player_pos, fire)
		winding = false
	elif not winding and can_fire and swarm.ability_timer[i] <= 0.0:
		if def.windup <= 0.0:
			_fire(swarm, i, def, player_pos, fire)
		else:
			swarm.ability_state[i] = State.WINDUP
			swarm.ability_timer[i] = def.windup
			windups.append(swarm.positions[i])
			winding = true
	swarm.holding[i] = 1 if can_fire or winding else 0


func _fire(swarm: SwarmSim, i: int, def: EnemyDef, player_pos: Vector2, fire: EnemyShotSim) -> void:
	var pos: Vector2 = swarm.positions[i]
	var aim: Vector2 = pos.direction_to(player_pos)
	fire.fire(pos + aim * def.radius, aim, def.shot_speed, def.shot_damage, def.shot_radius)
	shots.append(pos)
	swarm.ability_state[i] = State.READY
	swarm.ability_timer[i] = def.fire_interval
