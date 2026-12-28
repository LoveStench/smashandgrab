class_name ShooterTroop
extends RefCounted
## The group of shooters that ends a wave from rank A (DESIGN §5, Draft 68):
## they come in together, stop at a distance, glow, and fire one bullet pattern
## (PatternShots), then fight on like any other. One pattern at a time. Kill
## them all before they fire and it never comes. HordeWaves calls them up, the
## raid scene places them and ticks this.

enum Phase {
	IDLE,
	COMING,
	GATHER,
	TELL,
	FIRE,
	AIR,
}

## Bodies set to burst into a ring are waited for this long, then left to it.
const RING_SECONDS := 9.0
## After the bullets have reached the player's distance, this much more.
const AIR_REST := 0.6

var def: PatternDef
var phase: Phase = Phase.IDLE
var pattern: ShotPattern
var marks := MarkedBlasts.new()
## The raid must place the group now (it calls placed()).
var due: bool = false
## Swarm ids that take orders from here, not from RangedBehaviour.
var ids := PackedInt32Array()
## Swarm ids that burst into a ring when they die.
var ring_ids := PackedInt32Array()
## Where the shooters stand and how close they are to firing (0-1), for the view.
var glow_at := PackedVector2Array()
var glow: float = 0.0
## Where the ring carriers are, for the view.
var ring_at := PackedVector2Array()
## Where a wall will start and which way it goes, shown while it is told.
var line := PackedVector2Array()
var line_way := Vector2.ZERO
## Events, until the caller clears them.
var told := PackedVector2Array()
var volleys := PackedVector2Array()
var rings := PackedVector2Array()

var _rng := RandomNumberGenerator.new()
var _shots: PatternShots
var _left: float = 0.0
var _wait: float = 0.0
var _volley: int = 0
var _volleys: int = 0
var _last: String = ""
var _player := Vector2.INF
var _player_speed := Vector2.ZERO


func _init(pattern_def: PatternDef, rng_seed: int) -> void:
	def = pattern_def
	_rng.seed = rng_seed
	_shots = PatternShots.new(_rng)


## True from the call until the last bullets have passed: no new wave comes.
func is_busy() -> bool:
	return phase != Phase.IDLE


## Bodies called up that the raid has not placed yet.
func coming() -> int:
	return pattern.group if phase == Phase.COMING else 0


## A wave was let go: picks the pattern that ends it. Returns how many bodies
## will come (0 if the rank is too low, or fewer than that may still wake).
func call_up(rank: int, danger: int, room: int) -> int:
	if is_busy() or rank < def.from_rank:
		return 0
	pattern = roll(danger)
	if pattern == null or pattern.group > room:
		return 0
	_last = pattern.id
	phase = Phase.COMING
	_left = def.after_seconds
	return pattern.group


## A pattern this hulk may use, seldom the last one again.
func roll(danger: int) -> ShotPattern:
	var weights: Dictionary = { }
	for each: ShotPattern in def.patterns:
		if each.weight > 0.0 and danger >= each.least_danger:
			weights[each.id] = each.weight * (0.25 if each.id == _last else 1.0)
	return null if weights.is_empty() else def.pattern(DifficultyDef.roll_mix(weights, _rng))


## The bodies the raid put down for this pattern, by swarm id.
func placed(new_ids: PackedInt32Array) -> void:
	due = false
	if new_ids.is_empty():
		phase = Phase.IDLE
	elif pattern.kind == "ring":
		ring_ids.append_array(new_ids)
		phase = Phase.FIRE
		_left = RING_SECONDS
	else:
		ids = new_ids
		phase = Phase.GATHER
		_left = def.gather_seconds


## No more patterns (a life pod was set off): whoever is left fights alone.
func stop() -> void:
	due = false
	_stand_down()


## Call after the other behaviours think and before the swarm moves.
func tick(
	delta: float,
	swarm: SwarmSim,
	grid: RoomGrid,
	player_pos: Vector2,
	shots: EnemyShotSim,
) -> void:
	_watch(delta, player_pos)
	_find_rings(swarm)
	glow_at.clear()
	match phase:
		Phase.COMING:
			_left -= delta
			due = due or _left <= 0.0
		Phase.GATHER:
			_gather(delta, swarm, grid)
		Phase.TELL, Phase.FIRE:
			if pattern.kind == "ring":
				_await_rings(delta)
			else:
				_fire(delta, swarm, grid, shots)
		Phase.AIR:
			_left -= delta
			if _left <= 0.0:
				phase = Phase.IDLE


## This tick's dead: each ring carrier among them bursts into bullets.
func on_deaths(swarm: SwarmSim, shots: EnemyShotSim) -> void:
	if ring_ids.is_empty():
		return
	for k: int in swarm.death_ids.size():
		var at: int = ring_ids.find(swarm.death_ids[k])
		if at < 0:
			continue
		ring_ids.remove_at(at)
		_shots.ring(_of_kind("ring"), swarm.deaths[k], shots)
		rings.append(swarm.deaths[k])


func clear_events() -> void:
	told.clear()
	volleys.clear()
	rings.clear()
	marks.marked.clear()
	marks.landed.clear()


func _watch(delta: float, player_pos: Vector2) -> void:
	if _player != Vector2.INF and delta > 0.0:
		var speed: Vector2 = ((player_pos - _player) / delta).limit_length(200.0)
		_player_speed = _player_speed.lerp(speed, minf(delta * 8.0, 1.0))
	_player = player_pos


## Walks everyone up to standing distance, in sight. Glows once half of them are
## there, or with anyone who is when time runs out.
func _gather(delta: float, swarm: SwarmSim, grid: RoomGrid) -> void:
	_left -= delta
	var alive: int = 0
	var ready: int = 0
	for i: int in swarm.members(swarm_behaviour(swarm)):
		if not ids.has(swarm.ids[i]):
			continue
		alive += 1
		var stands: bool = _in_place(swarm.positions[i], grid)
		swarm.holding[i] = 1 if stands else 0
		ready += 1 if stands else 0
	if alive == 0 or (_left <= 0.0 and ready == 0):
		_stand_down()
	elif ready * 2 >= alive or _left <= 0.0:
		_begin_tell(swarm, grid)


func _begin_tell(swarm: SwarmSim, grid: RoomGrid) -> void:
	if pattern.kind == "wall":
		var stand := PackedVector2Array()
		for i: int in swarm.members(swarm_behaviour(swarm)):
			if ids.has(swarm.ids[i]) and swarm.holding[i] == 1:
				stand.append(swarm.positions[i])
		line = _shots.plan_wall(pattern, stand, _player, grid)
		if line.is_empty():
			pattern = _of_kind("fan")
		else:
			line_way = _way_of(line, _player)
	phase = Phase.TELL
	_wait = pattern.tell_seconds
	_volley = 0
	_volleys = _rng.randi_range(pattern.volleys_low, pattern.volleys_high)


## Square to the line, towards the player.
static func _way_of(points: PackedVector2Array, player: Vector2) -> Vector2:
	var side: Vector2 = points[0].direction_to(points[points.size() - 1])
	var way: Vector2 = side.orthogonal() if points.size() > 1 else points[0].direction_to(player)
	return way if way.dot(player - points[0]) >= 0.0 else -way


func _in_place(at: Vector2, grid: RoomGrid) -> bool:
	return at.distance_to(_player) <= def.stand_range and grid.line_clear(at, _player)


## The behaviour name of the creature that fires (its members in the swarm).
func swarm_behaviour(swarm: SwarmSim) -> String:
	for t: int in swarm.type_count():
		if swarm.def_of_type(t).id == pattern.creature:
			return swarm.def_of_type(t).behaviour
	return ""


## Glows, then fires volley after volley with whoever still stands.
func _fire(delta: float, swarm: SwarmSim, grid: RoomGrid, shots: EnemyShotSim) -> void:
	for i: int in swarm.members(swarm_behaviour(swarm)):
		if ids.has(swarm.ids[i]):
			swarm.holding[i] = 1
			if grid.line_clear(swarm.positions[i], _player):
				glow_at.append(swarm.positions[i])
	if glow_at.is_empty():
		_stand_down()
		return
	if phase == Phase.TELL and _wait == pattern.tell_seconds:
		told.append(glow_at[0])
	_wait -= delta
	glow = clampf(1.0 - _wait / pattern.tell_seconds, 0.0, 1.0)
	if _wait > 0.0:
		return
	phase = Phase.FIRE
	_volley_now(grid, shots)
	_volley += 1
	_wait = pattern.volley_gap
	if _volley >= _volleys:
		_end_fire()


func _volley_now(grid: RoomGrid, shots: EnemyShotSim) -> void:
	var from: Vector2 = glow_at[_volley % glow_at.size()]
	match pattern.kind:
		"mark":
			marks.mark(_led(grid), pattern.radius, pattern.damage, pattern.fuse_seconds)
			return
		"wall":
			_shots.wall(pattern, line, line_way, shots)
			line.clear()
		_:
			_shots.fan(pattern, from, _player, _volley, shots)
	volleys.append(from)


## Where the player will be in lead_seconds, on open floor.
func _led(grid: RoomGrid) -> Vector2:
	var at: Vector2 = _player + _player_speed * pattern.lead_seconds
	return at if grid.line_clear(_player, at) else _player


func _end_fire() -> void:
	ids.clear()
	glow = 0.0
	phase = Phase.AIR
	_left = pattern.fuse_seconds
	if pattern.kind != "mark":
		_left = def.stand_range / pattern.speed + AIR_REST


func _await_rings(delta: float) -> void:
	_left -= delta
	if ring_ids.is_empty():
		_end_fire()
	elif _left <= 0.0:
		phase = Phase.IDLE


func _find_rings(swarm: SwarmSim) -> void:
	ring_at.clear()
	if ring_ids.is_empty():
		return
	for i: int in swarm.members("burst"):
		if ring_ids.has(swarm.ids[i]):
			ring_at.append(swarm.positions[i])


func _of_kind(kind: String) -> ShotPattern:
	for each: ShotPattern in def.patterns:
		if each.kind == kind:
			return each
	return pattern


func _stand_down() -> void:
	ids.clear()
	line.clear()
	glow = 0.0
	glow_at.clear()
	phase = Phase.IDLE
