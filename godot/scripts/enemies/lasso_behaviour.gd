class_name LassoBehaviour
extends RefCounted
## The lasso creature: approaches on the ground field, holds at range with
## line of sight and, off cooldown, throws a fast visible tendril at where
## the player is (no wind-up; a dash dodges it). A tendril that reaches the
## player grabs them and reels them in at lasso_pull until the pull stops
## short of the lasso. A dash, lasso_break_damage taken or the lasso's death
## breaks the grab. One lasso holds the player at a time. Uses SwarmSim's
## ability_* arrays; events are cleared by the caller.

enum State {
	READY,
	THROWING,
	HOLDING,
}

const LOS_EVERY := 6
const FLAG_LOS := 1
const FLAG_CHECKED := 2
const RANGE_SLACK := 1.3 ## A tendril flies this many times attack_range before giving up.
const STOP_GAP := 10.0 ## The pull stops this far short of touching the lasso.
const GRAB_SLACK := 3.0

## Tendrils in flight: owner id, tip, velocity, distance left.
var tendril_owners := PackedInt32Array()
var tendril_tips := PackedVector2Array()
var _tendril_velocities := PackedVector2Array()
var _tendril_left := PackedFloat32Array()
## Stable id of the lasso holding the player, or -1.
var holder_id: int = -1
var throws := PackedVector2Array()
var grabs := PackedVector2Array()
var breaks := PackedVector2Array()

var _health_at_grab: float = 0.0
var _tick: int = 0


## Advances every lasso and tendril; returns the pull to apply to the player.
func step(
	swarm: SwarmSim,
	grid: RoomGrid,
	delta: float,
	player_pos: Vector2,
	player_radius: float,
	player_dashing: bool,
) -> Vector2:
	_tick += 1
	for i: int in swarm.count:
		var def: EnemyDef = swarm.def_of(i)
		if def.behaviour == "lasso" and swarm.awake[i] == 1:
			_think(swarm, grid, i, def, delta, player_pos)
	_fly_tendrils(swarm, grid, delta, player_pos, player_radius, player_dashing)
	return _pull(swarm, delta, player_pos, player_radius, player_dashing)


func is_holding() -> bool:
	return holder_id >= 0


func clear_events() -> void:
	throws.clear()
	grabs.clear()
	breaks.clear()


func clear() -> void:
	tendril_owners.clear()
	tendril_tips.clear()
	_tendril_velocities.clear()
	_tendril_left.clear()
	holder_id = -1
	clear_events()


func _think(
	swarm: SwarmSim,
	grid: RoomGrid,
	i: int,
	def: EnemyDef,
	delta: float,
	player_pos: Vector2,
) -> void:
	var pos: Vector2 = swarm.positions[i]
	swarm.ability_timer[i] = maxf(swarm.ability_timer[i] - delta, 0.0)
	if (i + _tick) % LOS_EVERY == 0 or swarm.ability_flags[i] & FLAG_CHECKED == 0:
		swarm.ability_flags[i] = FLAG_CHECKED | (
			FLAG_LOS if grid.line_clear(pos, player_pos) else 0
		)
	var in_range: bool = pos.distance_squared_to(player_pos) <= def.attack_range * def.attack_range
	var sees: bool = in_range and swarm.ability_flags[i] & FLAG_LOS != 0
	var state: int = swarm.ability_state[i]
	if state == State.READY and sees and swarm.ability_timer[i] <= 0.0 and holder_id < 0:
		_throw(swarm, i, def, player_pos)
		state = State.THROWING
	swarm.holding[i] = 1 if sees or state != State.READY else 0


func _throw(swarm: SwarmSim, i: int, def: EnemyDef, player_pos: Vector2) -> void:
	var pos: Vector2 = swarm.positions[i]
	tendril_owners.append(swarm.ids[i])
	tendril_tips.append(pos)
	_tendril_velocities.append(pos.direction_to(player_pos) * def.shot_speed)
	_tendril_left.append(def.attack_range * RANGE_SLACK)
	swarm.ability_state[i] = State.THROWING
	throws.append(pos)


func _fly_tendrils(
	swarm: SwarmSim,
	grid: RoomGrid,
	delta: float,
	player_pos: Vector2,
	player_radius: float,
	player_dashing: bool,
) -> void:
	var k: int = tendril_owners.size() - 1
	while k >= 0:
		var owner: int = swarm.index_of_id(tendril_owners[k])
		var step: Vector2 = _tendril_velocities[k] * delta
		tendril_tips[k] += step
		_tendril_left[k] -= step.length()
		var reach: float = player_radius + GRAB_SLACK
		if owner < 0:
			_drop_tendril(k)
		elif (
			holder_id < 0 and not player_dashing
			and tendril_tips[k].distance_to(player_pos) <= reach
		):
			_grab(swarm, owner, player_pos)
			_drop_tendril(k)
		elif grid.is_solid_at(tendril_tips[k]) or _tendril_left[k] <= 0.0:
			_rest(swarm, owner)
			_drop_tendril(k)
		k -= 1


func _grab(swarm: SwarmSim, owner: int, player_pos: Vector2) -> void:
	holder_id = swarm.ids[owner]
	_health_at_grab = swarm.health[owner]
	swarm.ability_state[owner] = State.HOLDING
	grabs.append(player_pos)


## Pull on the player from the holding lasso; releases the grab when broken.
func _pull(
	swarm: SwarmSim,
	delta: float,
	player_pos: Vector2,
	player_radius: float,
	player_dashing: bool,
) -> Vector2:
	if holder_id < 0:
		return Vector2.ZERO
	var i: int = swarm.index_of_id(holder_id)
	if i < 0 or swarm.health[i] <= 0.0:
		_release(swarm, -1, player_pos)
		return Vector2.ZERO
	var def: EnemyDef = swarm.def_of(i)
	if player_dashing or _health_at_grab - swarm.health[i] >= def.lasso_break_damage:
		_release(swarm, i, player_pos)
		return Vector2.ZERO
	var to_lasso: Vector2 = swarm.positions[i] - player_pos
	var room: float = to_lasso.length() - (def.radius + player_radius + STOP_GAP)
	if room <= 0.0:
		return Vector2.ZERO
	return to_lasso.normalized() * minf(def.lasso_pull * delta, room)


func _release(swarm: SwarmSim, i: int, at: Vector2) -> void:
	holder_id = -1
	breaks.append(at)
	if i >= 0:
		_rest(swarm, i)


## Back to ready, on cooldown.
func _rest(swarm: SwarmSim, i: int) -> void:
	swarm.ability_state[i] = State.READY
	swarm.ability_timer[i] = swarm.def_of(i).fire_interval


func _drop_tendril(k: int) -> void:
	tendril_owners.remove_at(k)
	tendril_tips.remove_at(k)
	_tendril_velocities.remove_at(k)
	_tendril_left.remove_at(k)
