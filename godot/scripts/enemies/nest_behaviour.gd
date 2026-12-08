class_name NestBehaviour
extends RefCounted
## Nests: anchored swarm members (shootable, they burst into gore) that spit
## creatures. A nest is active while the player is within the activation
## range, or for good once woken (shot, a howler scream or an alerted pack).
## Each spawn round comes every nest_spawn_interval and puts out
## 1 + threat / THREAT_PER_EXTRA creatures, up to nest_spawn_budget in all.
## Uses SwarmSim's ability_state (spawned so far), ability_timer and flags.

const THREAT_PER_EXTRA := 34.0
const FLAG_ACTIVATED := 1
const SPAWN_GAP := 10.0

var activations := PackedVector2Array()
var spawn_rounds := PackedVector2Array()
var _rng := RandomNumberGenerator.new()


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
) -> void:
	var nests: int = swarm.count
	for i: int in nests:
		var def: EnemyDef = swarm.def_of(i)
		if def.behaviour != "nest":
			continue
		var near: bool = swarm.positions[i].distance_to(player_pos) <= activation_range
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
	for i: int in swarm.count:
		if swarm.awake[i] == 0 and swarm.def_of(i).behaviour == "nest":
			if swarm.positions[i].distance_to(at) <= radius:
				swarm.awake[i] = 1
				woken += 1
	return woken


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
		var out: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * (def.radius + SPAWN_GAP)
		var creature: String = def.nest_spawn_for(swarm.ability_state[i] + 1)
		if not type_of.has(creature):
			creature = def.nest_spawn
		if swarm.spawn(at + out, type_of[creature], true) >= 0:
			swarm.ability_state[i] += 1
	spawn_rounds.append(at)
