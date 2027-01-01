class_name SwarmSim
extends RefCounted
## All swarm enemies as packed arrays, stepped once per physics tick. Every
## creature type shares the arrays (a type id per enemy, its EnemyDef by
## type), so mixed crowds share one spatial hash. Walkers follow the ground
## field; flyers the air field and do not jostle walkers. Sleeping enemies
## stay put until the player comes within agro_radius (or noise_radius while
## the player fires) or they are hurt, or a wake chain reaches them; once
## awake they chase until they die (sticky).
## Movement: shared flow field + decaying knockback, then overlap correction
## against neighbours (positional, so crowd density stays bounded and the
## neighbour checks stay cheap), with wall sliding. Enemies never push the player. Dead enemies are removed at
## the end of each step (swap-remove), so indices are stable within a step.

## Separation runs for a third of the swarm each tick (in turn), resolving
## this fraction of an overlap when it runs; max push per run in pixels.
const SEPARATION_EVERY := 3
const SEPARATION_RESPONSE := 1.0
const MAX_PUSH := 9.0
const BUCKET_SIZE := 16.0
## Bodies wider than this (brutes, nests, a captain) are few: they have an index
## of their own, so the rest look for neighbours only as far as a small body goes.
const BIG_BODY := 14.0
const BIG_BUCKET_SIZE := 64.0
## Each overlapping neighbour slows an enemy's own walk by this fraction, so
## pressure from the back of a crowd does not crush the front.
const CROWD_DAMPING := 0.35
const KNOCKBACK_DECAY := 8.0
const FLASH_TIME := 0.08
const DIRECT_CHASE_CELLS := 1
## Within this distance of the player (pixels) an enemy steers straight at
## it every tick; further out it rereads the flow field every second tick,
## on the ticks separation skips, and keeps its last heading in between.
const FRESH_HEADING_RANGE := RoomGrid.TILE * 2.0
## How far past its body an enemy feels for a closed bulkhead to bash (pixels).
const BASH_PROBE := 6.0
## Wake chain entries handled per step (perf: one bucket query each).
const CHAIN_PER_STEP := 24
## Deaths a step whose neighbours flinch (perf: one bucket query each).
const FLINCHES_PER_STEP := 6
## A bite recoil (EnemyDef.bite_recoil) takes this long.
const BITE_RECOIL_TIME := 0.18
## What moves each creature (_anchored): the flow field, nothing, or its own
## behaviour through `drives` (the Scorpion).
const WALKS := 0
const ROOTED := 1
const DRIVEN := 2
## A driven body wider than this still fits through a one-tile gap: it is drawn
## and shot at its own size, but walks at this one.
const DRIVEN_WIDTH := 14.0
## hit_source for what the Scorpion kills: no gun of yours.
const BY_THE_STALKER := 255

var count: int = 0
var capacity: int = 0
var positions := PackedVector2Array()
var facings := PackedFloat32Array()
var health := PackedFloat32Array()
var flash := PackedFloat32Array()
var deaths := PackedVector2Array() ## Filled by step(); the caller clears it.
## Direction of the killing hit for each entry in deaths (zero if unknown).
var death_directions := PackedVector2Array()
## Creature type of each entry in deaths.
var death_types := PackedByteArray()
## What dealt the last hit of each entry in deaths (hit_source at the time).
var death_sources := PackedByteArray()
## How it was dealt (GoreSplats.How), for the blood it leaves.
var death_hows := PackedByteArray()
## The stable id each entry in deaths had.
var death_ids := PackedInt32Array()
## The ids of those that burst on the player: nobody killed them.
var own_bursts := PackedInt32Array()
## Set by whoever deals damage, for the kill quests: the gun's number
## (ProjectileSim.guns), 0 for anything else.
var hit_source: int = 0
## Set the same way: a shot unless whoever deals the damage says otherwise.
var hit_how: int = GoreSplats.How.SHOT
var buckets: SpatialHash ## Index of current positions; see reindex().
var types := PackedByteArray()
## Stable id per enemy (indices move on swap-remove; ids never do).
var ids := PackedInt32Array()
## Looks-only variant per enemy (0..def.variants-1), rolled from variant_seed.
var variants := PackedByteArray()
## Seed for variant rolls (the level seed), so one seed gives one look.
var variant_seed: int = 0
var awake := PackedByteArray()
## Where each enemy was placed, and whether it mills about there while
## asleep (IdleBehaviour); its current idle goal and time left on it.
var homes := PackedVector2Array()
var idles := PackedByteArray()
var idle_targets := PackedVector2Array()
var idle_timers := PackedFloat32Array()
## Sleepers wake within this distance of the player.
var agro_radius: float = INF
## Gunfire noise (Draft 28): while above agro_radius, sleepers wake within
## it instead. The raid sets it to the fired weapon's noise each tick.
var noise_radius: float = 0.0
## Wake chains (Draft 28): an enemy that wakes wakes the sleepers within
## chain_radius of where it woke that it can see (Draft 29: not through
## walls), chain_delay seconds later, so a fight spreads. 0 = off.
var chain_radius: float = 0.0
var chain_delay: float = 0.3
## Off-screen half rate (perf): when on, enemies outside this rect (pixels;
## the raid sets the screen plus a margin each tick) are stepped every
## second tick with twice the delta. Nothing the player sees changes.
var half_rate_outside: bool = false
var full_rate_rect := Rect2()
## Where enemies woke this step (for the aggro cue). The caller clears it.
var woke := PackedVector2Array()
## Ranged enemies (behaviour hold_at_range), and whether each is holding its ground.
var ranged := PackedByteArray()
var holding := PackedByteArray()
## 1 while it runs from the player instead of at them (HowlerBehaviour).
var fleeing := PackedByteArray()
## Per-enemy state and timer owned by behaviour scripts (RangedBehaviour).
var ability_state := PackedByteArray()
var ability_timer := PackedFloat32Array()
var ability_flags := PackedByteArray()
## Closed bulkhead cells bashed this step and the damage dealt (caller clears).
var bash_cells: Array[Vector2i] = []
var bash_damage := PackedFloat32Array()
## Container cells smashed this step by enemies with container_bash, and
## the damage dealt (caller resolves and clears).
var smash_cells: Array[Vector2i] = []
var smash_damage := PackedFloat32Array()
## Takes a cell, true if it holds an intact container (the raid sets it;
## unset, nothing is smashed).
var smashable: Callable
## Where each driven creature is going, in pixels a second; its behaviour sets
## this and its facing every tick.
var drives := PackedVector2Array()
## What gets through to a driven creature: takes its index, the damage and the
## way the hit travelled, and returns the damage left.
var guard: Callable
## Every creature's health is this many times its def's (Draft 59). Kept here,
## not on the defs, which F3 writes back to disk.
var health_scale: float = 1.0
## Burning, plague, slow and nails (player guns, Draft 53).
var status: SwarmStatus
## What makes them move like animals; null (tests, the sandbox) for plain walking.
var gait: SwarmGait

var _chain_at := PackedVector2Array()
var _chain_due := PackedFloat32Array()
var _near := PackedInt32Array()

var _defs: Array[EnemyDef] = []
var _members := SwarmMembers.new()
var _next_id: int = 1
## The last _walk() began with open floor on all sides, so no shut bulkhead is
## in reach of it (a step, a radius and BASH_PROBE are less than a tile).
var _in_the_open: bool = false
## WALKS, ROOTED (nests: never move or attack) or DRIVEN.
var _anchored := PackedByteArray()
var _radius := PackedFloat32Array()
var _air := PackedByteArray()
var _max_radius: float = 0.0
## The widest creature that is not a big body, and where the big ones are.
var _small_radius: float = 0.0
var _big := PackedInt32Array()
var _big_buckets: SpatialHash
var _knock := PackedVector2Array()
var _headings := PackedVector2Array() ## Last flow-field heading (see FRESH_HEADING_RANGE).
var _hit_dir := PackedVector2Array()
var _hit_by := PackedByteArray()
var _hit_how := PackedByteArray()
var _attack_timer := PackedFloat32Array()
var _recoil := PackedFloat32Array() ## Bite recoil time left.
var _neighbours := PackedInt32Array()
var _crowd := PackedByteArray() ## Overlapping neighbours, from the last separation run.
var _tick: int = 0
## The grid's cell tables, held for one step() only (the grid does not change
## during a step): read inline, as a call per enemy costs more than the work.
var _clear_ground := PackedByteArray()
var _clear_air := PackedByteArray()
var _doors := PackedByteArray()
## Whether any bulkhead is shut: with none, nobody feels for one to bash.
var _any_shut: bool = false
var _grid_w: int = 0
var _grid_h: int = 0


func _init(def: EnemyDef, max_enemies: int, area: Vector2) -> void:
	_defs.append(def)
	_members.add_type(def)
	_note_radius(def.radius)
	capacity = max_enemies
	types.resize(capacity)
	ids.resize(capacity)
	variants.resize(capacity)
	_anchored.resize(capacity)
	drives.resize(capacity)
	awake.resize(capacity)
	homes.resize(capacity)
	idles.resize(capacity)
	idle_targets.resize(capacity)
	idle_timers.resize(capacity)
	ranged.resize(capacity)
	holding.resize(capacity)
	fleeing.resize(capacity)
	ability_state.resize(capacity)
	ability_timer.resize(capacity)
	ability_flags.resize(capacity)
	_radius.resize(capacity)
	_air.resize(capacity)
	positions.resize(capacity)
	_knock.resize(capacity)
	_headings.resize(capacity)
	_hit_dir.resize(capacity)
	_hit_by.resize(capacity)
	_hit_how.resize(capacity)
	facings.resize(capacity)
	health.resize(capacity)
	flash.resize(capacity)
	_attack_timer.resize(capacity)
	_recoil.resize(capacity)
	_crowd.resize(capacity)
	status = SwarmStatus.new(capacity)
	buckets = SpatialHash.new(area, BUCKET_SIZE)
	_big_buckets = SpatialHash.new(area, BIG_BUCKET_SIZE)


## The first type's def (the swarmer in a raid).
func enemy_def() -> EnemyDef:
	return _defs[0]


## Registers another creature type; returns its type id.
func add_type(def: EnemyDef) -> int:
	_defs.append(def)
	_members.add_type(def)
	_note_radius(def.radius)
	return _defs.size() - 1


func _note_radius(radius: float) -> void:
	_max_radius = maxf(_max_radius, radius)
	if radius <= BIG_BODY:
		_small_radius = maxf(_small_radius, radius)


## Indices of the enemies whose creature has `behaviour` (not "chase"), in
## index order. A copy, valid until the next spawn or removal.
func members(behaviour: String) -> PackedInt32Array:
	return _members.of(behaviour, types, count)


func type_count() -> int:
	return _defs.size()


func def_of_type(type: int) -> EnemyDef:
	return _defs[type]


func def_of(i: int) -> EnemyDef:
	return _defs[types[i]]


func radius_of(i: int) -> float:
	return _radius[i]


## Largest body radius of any type (for query reach).
func max_radius() -> float:
	return _max_radius


## Adds an enemy; returns its index, or -1 if the swarm is full.
func spawn(at: Vector2, type: int = 0, is_awake: bool = true) -> int:
	if count >= capacity or type < 0 or type >= _defs.size():
		return -1
	var def: EnemyDef = _defs[type]
	var i: int = count
	_members.stale = true
	types[i] = type
	ids[i] = _next_id
	variants[i] = roll_variant(variant_seed, _next_id, def.variants)
	_next_id += 1
	_anchored[i] = ROOTED if def.is_anchored() else (DRIVEN if def.is_driven() else WALKS)
	drives[i] = Vector2.ZERO
	awake[i] = 1 if is_awake else 0
	homes[i] = at
	idles[i] = 0
	idle_targets[i] = at
	idle_timers[i] = 0.0
	_radius[i] = def.radius
	_air[i] = 1 if def.flies() else 0
	ranged[i] = 1 if def.is_ranged() else 0
	holding[i] = 0
	fleeing[i] = 0
	ability_state[i] = 0
	ability_timer[i] = 0.0
	ability_flags[i] = 0
	positions[i] = at
	facings[i] = 0.0
	health[i] = def.max_health * health_scale
	flash[i] = 0.0
	_knock[i] = Vector2.ZERO
	_headings[i] = Vector2.ZERO
	_hit_dir[i] = Vector2.ZERO
	_hit_by[i] = 0
	_hit_how[i] = 0
	_attack_timer[i] = 0.0
	_recoil[i] = 0.0
	_crowd[i] = 0
	status.reset(i)
	if gait != null:
		gait.reset(i, def)
	count += 1
	return i


## What enemy i's health is when whole.
func full_health(i: int) -> float:
	return _defs[types[i]].max_health * health_scale


## Turns enemy i into another type of the same build (a creature into its
## elite), keeping its share of health.
func become(i: int, type: int) -> void:
	var share: float = health[i] / full_health(i)
	types[i] = type
	_radius[i] = _defs[type].radius
	health[i] = full_health(i) * share
	_members.stale = true


## Looks-only variant for the enemy with stable id `id` (deterministic).
static func roll_variant(seed_value: int, id: int, variant_count: int) -> int:
	if variant_count <= 1:
		return 0
	return posmod(hash(Vector2i(seed_value, id)), variant_count)


## Index of the enemy with stable id `id`, or -1 if it is gone.
func index_of_id(id: int) -> int:
	for i: int in count:
		if ids[i] == id:
			return i
	return -1


func clear() -> void:
	count = 0
	_members.stale = true
	clear_deaths()
	woke.clear()
	bash_cells.clear()
	bash_damage.clear()
	smash_cells.clear()
	smash_damage.clear()
	_chain_at.clear()
	_chain_due.clear()


## Empties this step's deaths (the caller does this after its cues).
func clear_deaths() -> void:
	deaths.clear()
	death_directions.clear()
	death_types.clear()
	death_sources.clear()
	death_hows.clear()
	death_ids.clear()
	own_bursts.clear()


## Returns true if this hit killed the enemy. `direction` is the way the hit
## travelled; the last one is reported with the death (for gore).
func damage(i: int, amount: float, direction: Vector2 = Vector2.ZERO) -> bool:
	if i < 0 or i >= count or health[i] <= 0.0:
		return false
	var dealt: float = amount * status.fuel if status.burn[i] > 0.0 else amount
	if _anchored[i] == DRIVEN and guard.is_valid():
		dealt = guard.call(i, dealt, direction)
		if dealt <= 0.0:
			return false
	health[i] -= dealt
	_hit_by[i] = hit_source
	_hit_how[i] = hit_how
	_wake(i)
	if direction != Vector2.ZERO:
		_hit_dir[i] = direction.normalized()
	flash[i] = FLASH_TIME
	return health[i] <= 0.0


## Damage over time (burning, plague, puddles): like `damage`, but it lands every
## tick, so it leaves the hit flash alone or the creature would strobe.
func wear_down(i: int, amount: float) -> bool:
	if i < 0 or i >= count:
		return false
	var flashing: float = flash[i]
	var killed: bool = damage(i, amount)
	flash[i] = flashing
	return killed


func knock(i: int, impulse: Vector2) -> void:
	if i >= 0 and i < count:
		_knock[i] += impulse * (1.0 - def_of(i).knockback_resist)


## Moves every enemy and resolves contact attacks. Returns damage dealt to
## the player this step. Flyers use `air_field` (the ground field if null).
func step(
	delta: float,
	grid: RoomGrid,
	field: FlowField,
	player_pos: Vector2,
	player_radius: float,
	air_field: FlowField = null,
) -> float:
	reindex()
	_index_big()
	_tick += 1
	_hold_grid(grid)
	if gait != null:
		gait.begin(delta, player_pos)
	var dealt: float = 0.0
	_spread_wakes(delta, grid)
	var wake_radius: float = maxf(agro_radius, noise_radius)
	var agro_sq: float = wake_radius * wake_radius
	var flyer_field: FlowField = air_field if air_field != null else field
	for i: int in count:
		if _anchored[i] != WALKS:
			if _anchored[i] == DRIVEN:
				_carry(i, delta, grid)
			continue
		if status.on[i] == 1 and status.nailed[i] != SwarmStatus.NONE:
			continue
		if awake[i] == 0:
			if positions[i].distance_squared_to(player_pos) > agro_sq:
				continue
			var heard_by: FlowField = flyer_field if _air[i] == 1 else field
			if not _within_walk(positions[i], heard_by, wake_radius):
				continue
			_wake(i)
		var half: bool = half_rate_outside and not full_rate_rect.has_point(positions[i])
		if half and (i + _tick) & 1 == 1:
			continue
		var dt: float = delta * 2.0 if half else delta
		var def: EnemyDef = _defs[types[i]]
		var pos: Vector2 = _move_one(
			i,
			def,
			dt,
			grid,
			flyer_field if _air[i] == 1 else field,
			player_pos,
			player_radius,
			half,
		)
		var reach: float = def.radius + player_radius + 4.0
		var near: bool = pos.distance_squared_to(player_pos) <= reach * reach
		# Most of a crowd has nothing to bite or bash: that is worth a call each.
		if near or not _in_the_open or _attack_timer[i] > 0.0 or def.container_bash > 0.0:
			dealt += _attack_one(i, def, dt, near, grid)
	_remove_dead()
	reindex()
	status.spread(self)
	_release_grid()
	return dealt


## Moves a driven creature the way its behaviour set, with its knocks and its
## neighbours. Walls stop it; only its behaviour hurts the player.
func _carry(i: int, delta: float, grid: RoomGrid) -> void:
	var def: EnemyDef = _defs[types[i]]
	flash[i] = maxf(0.0, flash[i] - delta)
	var along: Vector2 = drives[i]
	if status.on[i] == 1:
		if status.nailed[i] != SwarmStatus.NONE:
			return
		along *= status.speed_scale(i)
	var pos: Vector2 = positions[i]
	var push: Vector2 = Vector2.ZERO
	if holding[i] == 0 and (i + _tick) % SEPARATION_EVERY == 0:
		push = _separation(i, pos)
	var motion: Vector2 = (along + _knock[i]) * delta + push
	positions[i] = GridMover.move(grid, pos, motion, minf(def.radius, DRIVEN_WIDTH))
	_knock[i] *= maxf(0.0, 1.0 - KNOCKBACK_DECAY * delta)
	_attack_timer[i] = maxf(0.0, _attack_timer[i] - delta)
	if _attack_timer[i] <= 0.0:
		_bash_ahead(i, def)


## Something else moves enemy i from now on, through `drives` (the swarm at the Scorpion's scream).
func lead(i: int) -> void:
	if _anchored[i] == WALKS:
		_anchored[i] = DRIVEN
		drives[i] = Vector2.ZERO


## It goes back to moving itself, awake.
func let_go(i: int) -> void:
	if is_led(i):
		_anchored[i] = WALKS
		awake[i] = 1


func is_led(i: int) -> bool:
	return _anchored[i] == DRIVEN and not _defs[types[i]].is_driven()


## Stops a creature dead: no knock left.
func still(i: int) -> void:
	_knock[i] = Vector2.ZERO


## Takes enemy i out of the level without killing it. Indices move: never call
## this while looping over them upwards.
func take_away(i: int) -> void:
	if i >= 0 and i < count:
		_swap_remove(i)


func _hold_grid(grid: RoomGrid) -> void:
	_clear_ground = grid.clear_mask(true)
	_clear_air = grid.clear_mask(false)
	_doors = grid.door_costs()
	_any_shut = _doors.count(0) < _doors.size()
	_grid_w = grid.width
	_grid_h = grid.height


## Lets go of the tables, so a later change to the grid does not copy them.
func _release_grid() -> void:
	_clear_ground = PackedByteArray()
	_clear_air = PackedByteArray()
	_doors = PackedByteArray()


## Row-major index of the cell under `at`, or -1 off the grid.
func _cell_index(at: Vector2) -> int:
	var x: int = floori(at.x / RoomGrid.TILE)
	var y: int = floori(at.y / RoomGrid.TILE)
	if x < 0 or y < 0 or x >= _grid_w or y >= _grid_h:
		return -1
	return y * _grid_w + x


func _wake(i: int) -> void:
	if awake[i] == 0:
		awake[i] = 1
		woke.append(positions[i])
		if chain_radius > 0.0:
			_chain_at.append(positions[i])
			_chain_due.append(chain_delay)


## Agro and gunfire noise go by walking distance, not through walls (Draft
## 29, owner: "it feels weird when things get aggroed through walls"). An
## unbuilt field (unit tests that never aim one) falls back to straight
## distance, already checked by the caller.
func _within_walk(pos: Vector2, field: FlowField, radius: float) -> bool:
	if field == null or field.target_cell.x < 0:
		return true
	return field.path_pixels(pos) <= radius


## Wakes enemy i without starting a wake chain (hunters, Draft 29).
func wake_alone(i: int) -> void:
	if i >= 0 and i < count and awake[i] == 0:
		awake[i] = 1
		woke.append(positions[i])


## Enemies awake now (the horde cap reads it).
func awake_count() -> int:
	var n: int = 0
	for i: int in count:
		n += awake[i]
	return n


## Wake chain entries waiting to spread (tests and debug).
func chain_pending() -> int:
	return _chain_at.size()


## Counts down the wake chain; each due entry (up to CHAIN_PER_STEP a step)
## wakes the sleepers within chain_radius of it, which queue their own.
func _spread_wakes(delta: float, grid: RoomGrid) -> void:
	if _chain_at.is_empty():
		return
	var due := PackedVector2Array()
	var k: int = 0
	while k < _chain_at.size():
		_chain_due[k] -= delta
		if _chain_due[k] <= 0.0 and due.size() < CHAIN_PER_STEP:
			due.append(_chain_at[k])
			_chain_at.remove_at(k)
			_chain_due.remove_at(k)
		else:
			k += 1
	var radius_sq: float = chain_radius * chain_radius
	for at: Vector2 in due:
		_near.clear()
		buckets.query(at, chain_radius, _near)
		for j: int in _near:
			if j < count and awake[j] == 0 and positions[j].distance_squared_to(at) <= radius_sq:
				if grid.line_clear(at, positions[j]):
					_wake(j)


## Rebuilds the bucket index from current positions. step() does this itself;
## call it after spawning if you query before the next step.
func reindex() -> void:
	buckets.rebuild(positions, count)


func _index_big() -> void:
	_big.clear()
	for i: int in count:
		if _radius[i] > BIG_BODY:
			_big.append(i)
	_big_buckets.rebuild_some(positions, _big)


## Moves enemy i one tick and returns its new position.
func _move_one(
	i: int,
	def: EnemyDef,
	delta: float,
	grid: RoomGrid,
	field: FlowField,
	player_pos: Vector2,
	player_radius: float,
	half_rate: bool = false,
) -> Vector2:
	var pos: Vector2 = positions[i]
	var push: Vector2 = _separation(i, pos) if (i + _tick) % SEPARATION_EVERY == 0 else Vector2.ZERO
	var heading: Vector2 = Vector2.ZERO
	var speed: float = def.move_speed / (1.0 + _crowd[i] * CROWD_DAMPING)
	if status.on[i] == 1:
		speed *= status.speed_scale(i)
	var recoiling: bool = _recoil[i] > 0.0
	if recoiling:
		_recoil[i] -= delta
		heading = (pos - player_pos).normalized()
		speed = def.bite_recoil / BITE_RECOIL_TIME
	elif fleeing[i] == 1:
		heading = field.heading_away(pos, player_pos)
	elif holding[i] == 0:
		heading = _field_heading(i, pos, field, player_pos, half_rate)
		if gait != null:
			speed *= gait.pace[i]
	var knock: Vector2 = _knock[i]
	var walker: bool = _air[i] == 0
	pos = _walk(grid, pos, (heading * speed + knock) * delta + push, def.radius, walker)
	if knock != Vector2.ZERO:
		_knock[i] = knock * maxf(0.0, 1.0 - KNOCKBACK_DECAY * delta) if knock.length_squared() > 1.0 else Vector2.ZERO
	if flash[i] > 0.0:
		flash[i] = maxf(0.0, flash[i] - delta)
	if pos.distance_squared_to(player_pos) < (def.radius + player_radius) ** 2:
		pos = _keep_off_player(pos, def.radius, walker, grid, player_pos, player_radius)
	positions[i] = pos
	if recoiling or (heading == Vector2.ZERO and holding[i] == 1):
		facings[i] = (player_pos - pos).angle()
	elif heading != Vector2.ZERO:
		facings[i] = heading.angle()
	return pos


## GridMover.move with its fast path inline: a small move from a cell whose
## neighbours are all open needs no wall checks.
func _walk(grid: RoomGrid, pos: Vector2, motion: Vector2, radius: float, walker: bool) -> Vector2:
	if radius + maxf(absf(motion.x), absf(motion.y)) < GridMover.FAST_PATH_LIMIT:
		var x: int = floori(pos.x / RoomGrid.TILE) # _cell_index(), without the call.
		var y: int = floori(pos.y / RoomGrid.TILE)
		if x >= 0 and y >= 0 and x < _grid_w and y < _grid_h:
			if (_clear_ground if walker else _clear_air)[y * _grid_w + x] == 1:
				_in_the_open = true
				return pos + motion
	_in_the_open = false
	return GridMover.move(grid, pos, motion, radius, walker)


## Enemy i's flow-field heading: fresh near the player, on its odd ticks,
## when it has none yet and every step at half rate (those only step on even
## ticks); otherwise the one it kept from last tick.
func _field_heading(
	i: int,
	pos: Vector2,
	field: FlowField,
	player_pos: Vector2,
	always: bool,
) -> Vector2:
	var kept: Vector2 = _headings[i]
	var near: bool = pos.distance_squared_to(player_pos) < FRESH_HEADING_RANGE * FRESH_HEADING_RANGE
	if always or near or (i + _tick) & 1 == 1 or kept == Vector2.ZERO:
		kept = field.heading(pos, player_pos, DIRECT_CHASE_CELLS)
		if gait != null:
			var cell: int = _cell_index(pos)
			kept = gait.steer(i, kept, pos, cell >= 0 and _clear_ground[cell] == 1)
		_headings[i] = kept
	return kept


## Displacement that resolves part of this enemy's overlap with neighbours
## on the same layer (walkers with walkers, flyers with flyers).
func _separation(i: int, pos: Vector2) -> Vector2:
	var push := Vector2.ZERO
	var own: float = _radius[i]
	var layer: int = _air[i]
	var crowd: int = 0
	_neighbours.clear()
	buckets.query(pos, own + _small_radius, _neighbours)
	var small: int = _neighbours.size()
	if not _big.is_empty():
		_big_buckets.query(pos, own + _max_radius, _neighbours)
	var nth: int = 0
	for j: int in _neighbours:
		nth += 1
		if j == i or _air[j] != layer:
			continue
		var other: float = _radius[j]
		if nth <= small and other > BIG_BODY: # Comes again from its own index.
			continue
		var reach: float = own + other
		var away: Vector2 = pos - positions[j]
		var dist_sq: float = away.length_squared()
		if dist_sq >= reach * reach:
			continue
		crowd += 1
		if dist_sq < 0.0001:
			push += Vector2.RIGHT.rotated(i) * reach * 0.5
		else:
			var dist: float = sqrt(dist_sq)
			push += away * ((reach - dist) / dist * 0.5)
	_crowd[i] = mini(crowd, 255)
	return (push * SEPARATION_RESPONSE).limit_length(MAX_PUSH)


func _keep_off_player(
	pos: Vector2,
	radius: float,
	walker: bool,
	grid: RoomGrid,
	player_pos: Vector2,
	player_radius: float,
) -> Vector2:
	var min_dist: float = radius + player_radius
	var offset: Vector2 = pos - player_pos
	var dist: float = offset.length()
	if dist >= min_dist or dist < 0.001:
		return pos
	return GridMover.move(grid, pos, offset / dist * (min_dist - dist), radius, walker)


## Contact attack on the player when in reach; otherwise, a walker pressing
## against a closed bulkhead bashes it on the same cooldown, and one with
## container_bash touching a container smashes it (brutes, Draft 28: they
## stuck on crates beside their path).
func _attack_one(i: int, def: EnemyDef, delta: float, in_reach: bool, grid: RoomGrid) -> float:
	var timer: float = _attack_timer[i]
	if timer > 0.0:
		_attack_timer[i] = maxf(0.0, timer - delta)
		return 0.0
	if in_reach:
		if def.bursts():
			health[i] = 0.0
			own_bursts.append(ids[i])
			return 0.0
		_attack_timer[i] = def.attack_cooldown
		if def.bite_recoil > 0.0:
			_recoil[i] = BITE_RECOIL_TIME
		return def.contact_damage
	if holding[i] == 0 and _bash_ahead(i, def):
		return 0.0
	if def.container_bash > 0.0 and smashable.is_valid():
		var target: Vector2i = _smash_target(positions[i], def.radius + BASH_PROBE, grid)
		if target.x >= 0:
			_attack_timer[i] = def.attack_cooldown
			smash_cells.append(target)
			smash_damage.append(def.contact_damage * def.container_bash)
	return 0.0


## Bashes the closed bulkhead enemy i is pressed against. False if there is none.
func _bash_ahead(i: int, def: EnemyDef) -> bool:
	if not _any_shut or def.bulkhead_bash <= 0.0:
		return false
	var ahead: Vector2 = positions[i] + Vector2.from_angle(facings[i]) * (def.radius + BASH_PROBE)
	var k: int = _cell_index(ahead)
	if k < 0 or _doors[k] == 0:
		return false
	_attack_timer[i] = def.attack_cooldown
	bash_cells.append(Vector2i(k % _grid_w, k / _grid_w))
	bash_damage.append(def.contact_damage * def.bulkhead_bash)
	return true


## A container cell within `reach` of `pos`, or (-1, -1).
func _smash_target(pos: Vector2, reach: float, grid: RoomGrid) -> Vector2i:
	var lo: Vector2i = RoomGrid.world_to_cell(pos - Vector2(reach, reach))
	var hi: Vector2i = RoomGrid.world_to_cell(pos + Vector2(reach, reach))
	for y: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			var cell := Vector2i(x, y)
			if not grid.is_solid(cell) or not smashable.call(cell):
				continue
			var box := Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE)
			var nearest := Vector2(
				clampf(pos.x, box.position.x, box.end.x),
				clampf(pos.y, box.position.y, box.end.y),
			)
			if nearest.distance_squared_to(pos) <= reach * reach:
				return cell
	return Vector2i(-1, -1)


## The small creatures round this step's dead flinch away from them. Before
## anyone is removed, while the buckets still match the indices.
func _flinch_from_dead() -> void:
	var handled: int = 0
	for i: int in count:
		if health[i] > 0.0:
			continue
		handled += 1
		if handled > FLINCHES_PER_STEP:
			return
		_near.clear()
		buckets.query(positions[i], SwarmGait.FLINCH_REACH, _near)
		for j: int in _near:
			if awake[j] == 0 or health[j] <= 0.0:
				continue
			var away: Vector2 = positions[j] - positions[i]
			if away.length() < SwarmGait.FLINCH_REACH and gait.flinch(j):
				_knock[j] += away.normalized() * SwarmGait.FLINCH_KNOCK


func _remove_dead() -> void:
	if gait != null:
		_flinch_from_dead()
	var i: int = 0
	while i < count:
		if health[i] > 0.0:
			i += 1
			continue
		deaths.append(positions[i])
		status.on_death(i, positions[i])
		death_directions.append(_hit_dir[i])
		death_types.append(types[i])
		death_sources.append(_hit_by[i])
		death_hows.append(_hit_how[i])
		death_ids.append(ids[i])
		_swap_remove(i)


func _swap_remove(i: int) -> void:
	var last: int = count - 1
	_members.stale = true
	positions[i] = positions[last]
	types[i] = types[last]
	ids[i] = ids[last]
	variants[i] = variants[last]
	_anchored[i] = _anchored[last]
	drives[i] = drives[last]
	awake[i] = awake[last]
	homes[i] = homes[last]
	idles[i] = idles[last]
	idle_targets[i] = idle_targets[last]
	idle_timers[i] = idle_timers[last]
	ranged[i] = ranged[last]
	holding[i] = holding[last]
	fleeing[i] = fleeing[last]
	ability_state[i] = ability_state[last]
	ability_timer[i] = ability_timer[last]
	ability_flags[i] = ability_flags[last]
	_radius[i] = _radius[last]
	_air[i] = _air[last]
	facings[i] = facings[last]
	health[i] = health[last]
	flash[i] = flash[last]
	_knock[i] = _knock[last]
	_headings[i] = _headings[last]
	_hit_dir[i] = _hit_dir[last]
	_hit_by[i] = _hit_by[last]
	_hit_how[i] = _hit_how[last]
	_attack_timer[i] = _attack_timer[last]
	_recoil[i] = _recoil[last]
	_crowd[i] = _crowd[last]
	status.swap(i, last)
	if gait != null:
		gait.swap(i, last)
	count -= 1
