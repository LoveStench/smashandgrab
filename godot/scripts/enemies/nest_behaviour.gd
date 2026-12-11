class_name NestBehaviour
extends RefCounted
## Nests: anchored swarm members (shootable, they burst into gore) that spit
## creatures. A nest is active while the player is within the activation
## range with a clear line to the player (Draft 29: not through walls), or
## for good once woken (shot, a howler scream or an alerted pack). Spawns
## land only on open floor (gaps only for flyers; Draft 29 bug fix: walkers
## used to spawn into holes).
## Each spawn round comes every nest_spawn_interval and puts out
## 1 + threat / THREAT_PER_EXTRA creatures, up to nest_spawn_budget in all.
## Uses SwarmSim's ability_state (spawned so far), ability_timer and flags.

const THREAT_PER_EXTRA := 34.0
const FLAG_ACTIVATED := 1
const SPAWN_GAP := 10.0
## Directions tried for each spawn before it is skipped this round.
const SPAWN_TRIES := 8

var activations := PackedVector2Array()
var spawn_rounds := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _grid: RoomGrid


func _init(rng_seed: int) -> void:
	_rng.seed = rng_seed


## Steps every nest. `type_of` maps enemy ids to swarm types.
func step(
	swarm: SwarmSim,
	delta: float,
	player_pos: Vector2,
	activation_range: float,
	threat: float,
	type_of: Dictionary[String, int],
	grid: RoomGrid = null,
) -> void:
	_grid = grid
	for i: int in swarm.members("nest"):
		var def: EnemyDef = swarm.def_of(i)
		var near: bool = swarm.positions[i].distance_to(player_pos) <= activation_range
		if near and grid != null:
			near = grid.line_clear(swarm.positions[i], player_pos)
		if not near and swarm.awake[i] == 0:
			continue
		if swarm.ability_flags[i] & FLAG_ACTIVATED == 0:
			swarm.ability_flags[i] |= FLAG_ACTIVATED
			swarm.ability_timer[i] = def.nest_spawn_interval * 0.5
			activations.append(swarm.positions[i])
		_tick_spawns(swarm, i, def, delta, threat, type_of)


## Spawns per round at this threat (0-100).
static func round_size(threat: float) -> int:
	return 1 + floori(maxf(threat, 0.0) / THREAT_PER_EXTRA)


## Wakes every nest within `radius` of `at` for good. Returns how many woke.
static func wake_within(swarm: SwarmSim, at: Vector2, radius: float) -> int:
	var woken: int = 0
	for i: int in swarm.members("nest"):
		if swarm.awake[i] == 0:
			if swarm.positions[i].distance_to(at) <= radius:
				swarm.awake[i] = 1
				woken += 1
	return woken


## A point `reach` from `at` on open floor (flyers may hover over gaps), or
## INF if none of SPAWN_TRIES directions has one. No grid: any direction.
func _spawn_spot(at: Vector2, reach: float, flies: bool) -> Vector2:
	for k: int in SPAWN_TRIES:
		var spot: Vector2 = at + Vector2.from_angle(_rng.randf() * TAU) * reach
		if _grid == null:
			return spot
		var cell: Vector2i = RoomGrid.world_to_cell(spot)
		if not _grid.is_solid(cell) and (flies or not _grid.is_gap(cell)):
			return spot
	return Vector2.INF


func clear_events() -> void:
	activations.clear()
	spawn_rounds.clear()


func _tick_spawns(
	swarm: SwarmSim,
	i: int,
	def: EnemyDef,
	delta: float,
	threat: float,
	type_of: Dictionary[String, int],
) -> void:
	var left: int = def.nest_spawn_budget - swarm.ability_state[i]
	if left <= 0 or not type_of.has(def.nest_spawn):
		return
	swarm.ability_timer[i] -= delta
	if swarm.ability_timer[i] > 0.0:
		return
	swarm.ability_timer[i] = def.nest_spawn_interval
	var amount: int = mini(round_size(threat), left)
	var at: Vector2 = swarm.positions[i]
	for k: int in amount:
		var creature: String = def.nest_spawn_for(swarm.ability_state[i] + 1)
		if not type_of.has(creature):
			creature = def.nest_spawn
		var type: int = type_of[creature]
		var spot: Vector2 = _spawn_spot(at, def.radius + SPAWN_GAP, swarm.def_of_type(type).flies())
		if spot != Vector2.INF and swarm.spawn(spot, type, true) >= 0:
			swarm.ability_state[i] += 1
	spawn_rounds.append(at)
