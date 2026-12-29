class_name HordeWaves
extends RefCounted
## The waves of the horde from rank B until a life pod is set off (DESIGN §5,
## Draft 66). It keeps the beat (WaveClock), picks a shape that fits the ways
## into the fight (WaveRoutes), lays its bodies out (WavePour) and holds threat
## through each breath. A howler's scream calls one more wave on top of it all
## (Draft 80), at any rank. The raid scene ticks it, spawns what is `due`, draws
## `warned` and plays the cues.

## A body stands for this speed when arrival times are worked out (pixels a
## second: a swarmer).
const WALK_SPEED := 125.0
## Counting who still stands is a pass over the swarm; this often is enough.
const COUNT_EVERY := 0.25
## Pixels between the shooters of a group as they come in.
const TROOP_APART := 26.0

var def: WaveDef
var clock: WaveClock
## The wave being warned of or fought.
var shape: WaveShape
## Where bodies appear this tick (INF: anywhere off screen).
var due := PackedVector2Array()
## The same for a wave a howler called, and its shape.
var called_due := PackedVector2Array()
var called_shape: WaveShape
## Where the coming wave will show itself, until the caller clears it.
var warned := PackedVector2Array()
## A breath began this tick.
var breath_began: bool = false
## The shooters that end a wave from rank A (null: none come).
var troop: ShooterTroop

var _rng := RandomNumberGenerator.new()
var _pour: WavePour
var _called: WavePour
var _angles := PackedFloat32Array()
var _camped_at := Vector2.INF
var _last_shape: String = ""
var _standing: int = 0
var _count_wait: float = 0.0


func _init(wave_def: WaveDef, rng_seed: int) -> void:
	def = wave_def
	_rng.seed = rng_seed
	clock = WaveClock.new(def)
	_pour = WavePour.new(_rng, def.longest_wait)
	_called = WavePour.new(_rng, def.longest_wait)


## Whether the horde comes in waves now: from rank B, until a pod is set off.
static func wanted(run: RaidRun) -> bool:
	return run.threat.rank() >= 1 and not run.horde_out() and not run.is_over()


## Advances the waves by one tick. `view` is the visible screen in cells.
func tick(
	delta: float,
	run: RaidRun,
	swarm: SwarmSim,
	grid: RoomGrid,
	field: FlowField,
	view: Rect2i,
) -> void:
	due = PackedVector2Array()
	breath_began = false
	if run.horde_out() or run.is_over():
		stop(run)
		return
	var hot: bool = wanted(run)
	run.stream_share = def.straggler_share if hot else 1.0
	var idle: bool = clock.phase == WaveClock.Phase.IDLE
	var room: int = run.stream_room(swarm.awake_count() + coming()) if idle else 0
	var firing: bool = troop != null and troop.is_busy()
	clock.tick(delta, hot and room >= def.smallest, _count_standing(delta, swarm), firing)
	match clock.began:
		WaveClock.Phase.WARN:
			_warn(_ways_in(run, grid, field, view), field)
		WaveClock.Phase.FIGHT:
			_release(run, swarm, _ways_in(run, grid, field, view))
		WaveClock.Phase.BREATH:
			breath_began = true
	run.threat.held = clock.breathing()
	if _pour.size() > 0:
		due = _pour.tick(delta, grid, view)


## A howler screamed: a whole wave more, on top of the one being fought and
## outside the beat, so there is no breath for it. It is warned of like any
## other, and only as many come as the awake cap has room for.
func call_extra(
	run: RaidRun,
	swarm: SwarmSim,
	grid: RoomGrid,
	field: FlowField,
	view: Rect2i,
) -> void:
	var ways: Array[WaveWay] = _ways_in(run, grid, field, view)
	var pick: WaveShape = roll_shape(ways.size(), false)
	var room: int = run.stream_room(swarm.awake_count() + coming())
	if pick == null or room <= 0 or run.is_over():
		return
	called_shape = pick
	var used: Array[WaveWay] = WaveRoutes.pick(pick, ways, _rng)
	for way: WaveWay in used:
		warned.append(way.nearest())
	var size: int = mini(maxi(roundi(wave_size(run) * pick.size), def.smallest), room)
	_called.lay(pick, size, used, WALK_SPEED * pick.rush, def.warn_seconds)


## Lets the bodies of called waves go; also while a life pod is set off.
func tick_called(delta: float, grid: RoomGrid, view: Rect2i) -> void:
	called_due = _called.tick(delta, grid, view) if _called.size() > 0 else PackedVector2Array()


## Bodies let go that have not appeared yet. They count towards the awake cap,
## or the stream and the next wave would fill the same room again.
func coming() -> int:
	return _pour.size() + _called.size() + (troop.coming() if troop != null else 0)


## A life pod was set off: no more waves, no more breaths.
func stop(run: RaidRun) -> void:
	clock.stop()
	_pour.clear()
	if troop != null:
		troop.stop()
	run.threat.held = false
	run.stream_share = 1.0


## What a body rolled as `kind` becomes in this wave: a shape may turn the
## small creatures into its own kind. Tough ones always stay what they are.
func kind_for(kind: EnemyDef, of: WaveShape = shape) -> String:
	if of == null or of.small_kind.is_empty() or not SwarmGait.is_small(kind):
		return kind.id
	return of.small_kind


func _ways_in(run: RaidRun, grid: RoomGrid, field: FlowField, view: Rect2i) -> Array[WaveWay]:
	return WaveRoutes.find(
		grid,
		field,
		view,
		run.pods.positions,
		run.def.pod_no_spawn_radius,
		def.approach_cells,
		def.longest_walk,
	)


## Picks the shape and shows where it will come from.
func _warn(ways: Array[WaveWay], field: FlowField) -> void:
	var player_at: Vector2 = RoomGrid.cell_center(field.target_cell)
	var camping: bool = _camped_at.distance_to(player_at) < def.camp_distance
	_camped_at = player_at
	shape = roll_shape(ways.size(), camping)
	_angles.clear()
	warned.clear()
	if shape == null:
		return
	_last_shape = shape.id
	for way: WaveWay in WaveRoutes.pick(shape, ways, _rng):
		_angles.append(way.angle)
		warned.append(way.nearest())


## A shape that fits `ways` ways in, seldom the last one again. Null only if
## there is no way in at all.
func roll_shape(ways: int, camping: bool) -> WaveShape:
	var noose: WaveShape = def.shape("noose")
	if camping and noose != null and ways >= noose.needs_ways:
		if _rng.randf() < def.camp_noose_chance:
			return noose
	var weights: Dictionary = { }
	for each: WaveShape in def.shapes:
		if ways >= each.needs_ways and each.weight > 0.0:
			weights[each.id] = each.weight * (0.25 if each.id == _last_shape else 1.0)
	if weights.is_empty() or ways <= 0:
		return null
	return def.shape(DifficultyDef.roll_mix(weights, _rng))


## The warning is up: lays the bodies out on the ways that were shown, found
## again because the player has moved since.
func _release(run: RaidRun, swarm: SwarmSim, ways: Array[WaveWay]) -> void:
	if swarm.gait != null:
		swarm.gait.discharge(swarm.count)
	clock.wave_size = 0
	_standing = 0
	var used: Array[WaveWay] = _same_ways(ways)
	if shape == null or used.is_empty():
		return
	var size: int = roundi(
		wave_size(run) * shape.size * _rng.randf_range(def.size_low, def.size_high)
	)
	var room: int = run.stream_room(swarm.awake_count() + coming())
	if troop != null:
		room -= troop.call_up(run.threat.rank(), run.difficulty.danger, room - def.smallest)
	size = mini(maxi(size, def.smallest), room)
	var second: int = roundi(size * def.bite_share) if _rng.randf() < def.bite_chance else 0
	var speed: float = WALK_SPEED * shape.rush
	_pour.lay(shape, size - second, used, speed, 0.0)
	if second > 0:
		var later: float = _rng.randf_range(def.bite_after_low, def.bite_after_high)
		_pour.lay(shape, second, [used[_rng.randi_range(0, used.size() - 1)]], speed, later)
	clock.wave_size = maxi(size, 0)
	_standing = clock.wave_size


## Where the shooters come in: together, off screen, down a way the wave uses.
## Empty if there is no such place now.
func troop_spots(
	run: RaidRun,
	grid: RoomGrid,
	field: FlowField,
	view: Rect2i,
) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var ways: Array[WaveWay] = _ways_in(run, grid, field, view)
	var used: Array[WaveWay] = _same_ways(ways)
	if used.is_empty():
		used = ways
	if used.is_empty():
		return spots
	var anchor: Vector2 = used[_rng.randi_range(0, used.size() - 1)].nearest()
	for k: int in troop.pattern.group:
		var at: Vector2 = anchor + Vector2.from_angle(k * 2.4) * TROOP_APART * sqrt(k)
		var cell: Vector2i = RoomGrid.world_to_cell(at)
		var fits: bool = grid.is_clear(cell) and not view.has_point(cell)
		spots.append(at if fits and grid.line_clear(anchor, at) else anchor)
	return spots


## Bodies in a plain wave now: what the stream would send in wave_seconds.
func wave_size(run: RaidRun) -> float:
	var rate: float = run.spawner.stream_rate(run.threat.value) * run.difficulty.spawn_scale
	return rate * def.wave_seconds


## For each side that was warned of, the way that is nearest to it now.
func _same_ways(ways: Array[WaveWay]) -> Array[WaveWay]:
	var used: Array[WaveWay] = []
	for angle: float in _angles:
		var best: WaveWay = null
		for way: WaveWay in ways:
			if best == null or _turn(way, angle) < _turn(best, angle):
				best = way
		if best != null and not used.has(best):
			used.append(best)
	return used


static func _turn(way: WaveWay, angle: float) -> float:
	return absf(angle_difference(way.angle, angle))


func _count_standing(delta: float, swarm: SwarmSim) -> int:
	_count_wait -= delta
	if _count_wait <= 0.0 and clock.phase == WaveClock.Phase.FIGHT and swarm.gait != null:
		_count_wait = COUNT_EVERY
		_standing = swarm.gait.enlisted_count(swarm.count) + _pour.size()
	return _standing
