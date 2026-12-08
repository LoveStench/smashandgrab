class_name IdleBehaviour
extends RefCounted
## Sleepers that mill about instead of standing frozen (2b playtest): each
## enemy marked to idle drifts slowly towards a goal near its home spot, and
## picks a new goal (or pauses and looks round) every few seconds. Goals are
## rolled from the level seed and the enemy's stable id, so one seed gives
## one dance and neighbours stay out of step. Only sleepers within `reach` of
## the player are stepped, a quarter of them each tick.

const STAGGER := 4
const ARRIVE := 2.0
const PAUSE_CHANCE := 0.35

## Drift speed (px/s), how far from home a goal can be (px), seconds per goal.
var speed: float = 20.0
var wander: float = 48.0
var min_seconds: float = 1.5
var max_seconds: float = 4.0
var seed_value: int = 0

var _tick: int = 0
var _rng := RandomNumberGenerator.new()


func _init(level_seed: int = 0) -> void:
	seed_value = level_seed


func step(swarm: SwarmSim, grid: RoomGrid, delta: float, player_pos: Vector2, reach: float) -> void:
	_tick += 1
	var reach_sq: float = reach * reach
	var dt: float = delta * STAGGER
	for i: int in swarm.count:
		if (i + _tick) % STAGGER != 0 or swarm.idles[i] == 0 or swarm.awake[i] == 1:
			continue
		if swarm.positions[i].distance_squared_to(player_pos) > reach_sq:
			continue
		swarm.idle_timers[i] -= dt
		if swarm.idle_timers[i] <= 0.0:
			_pick_goal(swarm, i)
		_drift(swarm, grid, i, dt)


## Rolls enemy i's next goal: a spot within `wander` of home, or a pause
## where it stays and turns to look somewhere new.
func _pick_goal(swarm: SwarmSim, i: int) -> void:
	var rng: RandomNumberGenerator = _rng
	rng.seed = hash(Vector3i(seed_value, swarm.ids[i], _tick))
	swarm.idle_timers[i] = rng.randf_range(min_seconds, max_seconds)
	if rng.randf() < PAUSE_CHANCE:
		swarm.idle_targets[i] = swarm.positions[i]
		swarm.facings[i] = rng.randf() * TAU
		return
	var offset: Vector2 = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.0) * wander
	swarm.idle_targets[i] = swarm.homes[i] + offset


func _drift(swarm: SwarmSim, grid: RoomGrid, i: int, dt: float) -> void:
	var pos: Vector2 = swarm.positions[i]
	var to_goal: Vector2 = swarm.idle_targets[i] - pos
	if to_goal.length_squared() <= ARRIVE * ARRIVE:
		return
	var motion: Vector2 = to_goal.limit_length(speed * dt)
	var def: EnemyDef = swarm.def_of(i)
	swarm.positions[i] = GridMover.move(grid, pos, motion, def.radius, not def.flies())
	swarm.facings[i] = motion.angle()
