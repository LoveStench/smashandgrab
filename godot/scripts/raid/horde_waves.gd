class_name HordeWaves
extends RefCounted
## The waves of the horde from rank B until a life pod is set off (DESIGN §5,
## Draft 66). It keeps the beat (WaveClock), picks a shape that fits the ways
## into the fight (WaveRoutes), lays its bodies out (WavePour) and holds threat
## through each breath. A howler's scream calls one more wave on top of it all
## (Draft 80), at any rank. At rank S (Draft 87) a wave is two shapes at once, a
## captain leads it, and part of it waits to land among the shooters' bullets.
## The raid scene ticks it, spawns what is `due`, draws `warned` and plays the
## cues.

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
## Their shape. `shape` may already be the next wave's, or none.
var due_shape: WaveShape
## The second shape of a rank S wave (null: none), and its bodies.
var beside: WaveShape
var beside_due := PackedVector2Array()
var beside_due_shape: WaveShape
## A captain must be placed now (the caller clears it).
var captain_due: bool = false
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
var _beside: WavePour
var _angles := PackedFloat32Array()
var _beside_angles := PackedFloat32Array()
## Bodies that wait for the shooters to glow.
var _late: int = 0
## Bodies of each shape that have come in, for its front and back.
var _landed: Dictionary[String, int] = { }
var _camped_at := Vector2.INF
var _last_shape: String = ""
var _standing: int = 0
var _count_wait: float = 0.0
## The ways in found last, and the field, its build and the screen they were found for.
var _ways: Array[WaveWay] = []
var _ways_for: Array = []


func _init(wave_def: WaveDef, rng_seed: int) -> void:
	def = wave_def
	_rng.seed = rng_seed
	clock = WaveClock.new(def)
	_pour = WavePour.new(_rng, def.longest_wait)
	_called = WavePour.new(_rng, def.longest_wait)
	_beside = WavePour.new(_rng, def.longest_wait)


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
	beside_due = PackedVector2Array()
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
			_warn(run, _ways_in(run, grid, field, view), field)
		WaveClock.Phase.FIGHT:
			_release(run, swarm, _ways_in(run, grid, field, view))
		WaveClock.Phase.BREATH:
			breath_began = true
			_late = 0
	run.threat.held = clock.breathing()
	if _late > 0 and _bullets_near():
		_pour.lay(shape, _late, _same_ways(_ways_in(run, grid, field, view)), _speed(), 0.0)
		_late = 0
	if _pour.size() > 0:
		due = _pour.tick(delta, grid, view)
		due_shape = _pour.shape
	if _beside.size() > 0:
		beside_due = _beside.tick(delta, grid, view)
		beside_due_shape = _beside.shape


## The shooters glow or fire, or none are left to wait for.
func _bullets_near() -> bool:
	if troop == null or not troop.is_busy():
		return true
	return troop.phase >= ShooterTroop.Phase.TELL


func _speed(of: WaveShape = shape) -> float:
	return WALK_SPEED * of.rush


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
	# A scream brings a wave at any rank; the shapes start at rank B.
	var rank: int = maxi(run.threat.rank(), 1)
	var pick: WaveShape = roll_shape(ways.size(), false, rank, run.difficulty.danger)
	var room: int = run.stream_room(swarm.awake_count() + coming())
	if pick == null or room <= 0 or run.is_over():
		return
	called_shape = pick
	_landed.erase(pick.id)
	var used: Array[WaveWay] = WaveRoutes.pick(pick, ways, _rng)
	for way: WaveWay in used:
		warned.append(way.nearest())
	var size: int = mini(maxi(roundi(wave_size(run) * pick.size), def.smallest), room)
	_called.lay(pick, size, used, _speed(pick), def.warn_seconds)


## Lets the bodies of called waves go; also while a life pod is set off.
func tick_called(delta: float, grid: RoomGrid, view: Rect2i) -> void:
	called_due = _called.tick(delta, grid, view) if _called.size() > 0 else PackedVector2Array()


## Bodies let go that have not appeared yet. They count towards the awake cap,
## or the stream and the next wave would fill the same room again.
func coming() -> int:
	var shooters: int = troop.coming() if troop != null else 0
	return _pour.size() + _beside.size() + _late + _called.size() + shooters


## A life pod was set off: no more waves, no more breaths.
func stop(run: RaidRun) -> void:
	clock.stop()
	_pour.clear()
	_beside.clear()
	_late = 0
	captain_due = false
	if troop != null:
		troop.stop()
	run.threat.held = false
	run.stream_share = 1.0


## What the next body of `of` to come in is, rolled as `kind`: its front and its
## back come first.
func next_body(kind: EnemyDef, of: WaveShape) -> String:
	if of == null:
		return kind.id
	var nth: int = _landed.get(of.id, 0)
	_landed[of.id] = nth + 1
	var must: String = of.kind_of(nth)
	return must if not must.is_empty() else kind_for(kind, of)


## What a body rolled as `kind` becomes in this wave: a shape may turn the
## small creatures into its own kind. Tough ones always stay what they are.
func kind_for(kind: EnemyDef, of: WaveShape = shape) -> String:
	if of == null or of.small_kind.is_empty() or not SwarmGait.is_small(kind):
		return kind.id
	return of.small_kind


## The search costs a few ms, and a wave, its captain and its shooters all ask in
## one tick: it runs again only if the field or the screen has moved.
func _ways_in(run: RaidRun, grid: RoomGrid, field: FlowField, view: Rect2i) -> Array[WaveWay]:
	var asked: Array = [field.get_instance_id(), field.builds(), view]
	if asked != _ways_for:
		_ways_for = asked
		_ways = WaveRoutes.find(
			grid,
			field,
			view,
			run.pods.positions,
			run.def.pod_no_spawn_radius,
			def.approach_cells,
			def.longest_walk,
		)
	return _ways


## Picks the shape (two at rank S) and shows where it will come from.
func _warn(run: RaidRun, ways: Array[WaveWay], field: FlowField) -> void:
	var player_at: Vector2 = RoomGrid.cell_center(field.target_cell)
	var camping: bool = _camped_at.distance_to(player_at) < def.camp_distance
	_camped_at = player_at
	var rank: int = run.threat.rank()
	var danger: int = run.difficulty.danger
	shape = roll_shape(ways.size(), camping, rank, danger)
	beside = null
	_angles.clear()
	_beside_angles.clear()
	warned.clear()
	if shape == null:
		return
	_last_shape = shape.id
	var used: Array[WaveWay] = WaveRoutes.pick(shape, ways, _rng)
	for way: WaveWay in used:
		_angles.append(way.angle)
		warned.append(way.nearest())
	if rank >= def.double_from_rank:
		beside = roll_shape(ways.size(), false, rank, danger)
	if beside == shape:
		beside = null
	if beside == null:
		return
	for way: WaveWay in _ways_beside(used, WaveRoutes.pick(beside, ways, _rng), ways.size()):
		_beside_angles.append(way.angle)
		if not used.has(way):
			warned.append(way.nearest())


## The ways of the second shape. Where the two together would close the last
## way out, it comes down the ways of the first.
static func _ways_beside(
	used: Array[WaveWay],
	wanted_ways: Array[WaveWay],
	ways: int,
) -> Array[WaveWay]:
	var closed: int = used.size()
	for way: WaveWay in wanted_ways:
		closed += 0 if used.has(way) else 1
	return used if closed >= ways else wanted_ways


## A shape that fits `ways` ways in, seldom the last one again. Null only if
## there is no way in at all.
func roll_shape(ways: int, camping: bool, rank: int = 1, danger: int = 0) -> WaveShape:
	var noose: WaveShape = def.shape("noose")
	if camping and noose != null and ways >= noose.needs_ways:
		if _rng.randf() < def.camp_noose_chance:
			return noose
	var weights: Dictionary = { }
	for each: WaveShape in def.shapes:
		if each.fits(ways, rank, danger):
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
	_late = 0
	_landed.clear()
	var used: Array[WaveWay] = _same_ways(ways)
	if shape == null or used.is_empty():
		return
	var rank: int = run.threat.rank()
	var bodies: float = wave_size(run) * _rng.randf_range(def.size_low, def.size_high)
	var share: float = def.double_share if beside != null else 0.0
	var side: float = bodies * share * (beside.size if beside != null else 0.0)
	var both: float = bodies * (1.0 - share) * shape.size + side
	var room: int = run.stream_room(swarm.awake_count() + coming())
	captain_due = rank >= def.captain_from_rank
	room -= 1 if captain_due else 0
	if troop != null:
		room -= troop.call_up(rank, run.difficulty.danger, room - def.smallest)
	var size: int = mini(maxi(roundi(both), def.smallest), room)
	var aside: int = roundi(size * side / both)
	if aside > 0:
		_beside.lay(beside, aside, _same_ways(ways, _beside_angles), _speed(beside), 0.0)
	_lay_first(size - aside, used, rank)
	clock.wave_size = maxi(size, 0)
	_standing = clock.wave_size


## Lays the wave's own shape. Part of it may come later: as a second bite, or,
## at rank S with shooters on their way, among their bullets.
func _lay_first(size: int, used: Array[WaveWay], rank: int) -> void:
	if rank >= def.overlap_from_rank and troop != null and troop.is_busy():
		_late = roundi(maxi(size, 0) * def.overlap_share)
		_pour.lay(shape, size - _late, used, _speed(), 0.0)
		return
	var second: int = roundi(size * def.bite_share) if _rng.randf() < def.bite_chance else 0
	_pour.lay(shape, size - second, used, _speed(), 0.0)
	if second > 0:
		var later: float = _rng.randf_range(def.bite_after_low, def.bite_after_high)
		var way: WaveWay = used[_rng.randi_range(0, used.size() - 1)]
		_pour.lay(shape, second, [way], _speed(), later)


## Where the shooters come in: together, off screen, down a way the wave uses.
## Empty if there is no such place now.
func troop_spots(
	run: RaidRun,
	grid: RoomGrid,
	field: FlowField,
	view: Rect2i,
) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var anchor: Vector2 = way_spot(run, grid, field, view)
	if anchor == Vector2.INF:
		return spots
	for k: int in troop.pattern.group:
		var at: Vector2 = anchor + Vector2.from_angle(k * 2.4) * TROOP_APART * sqrt(k)
		var cell: Vector2i = RoomGrid.world_to_cell(at)
		var fits: bool = grid.is_clear(cell) and not view.has_point(cell)
		spots.append(at if fits and grid.line_clear(anchor, at) else anchor)
	return spots


## Off screen, down a way the wave uses; INF if there is no such place now.
func way_spot(run: RaidRun, grid: RoomGrid, field: FlowField, view: Rect2i) -> Vector2:
	var ways: Array[WaveWay] = _ways_in(run, grid, field, view)
	var used: Array[WaveWay] = _same_ways(ways)
	if used.is_empty():
		used = ways
	if used.is_empty():
		return Vector2.INF
	return used[_rng.randi_range(0, used.size() - 1)].nearest()


## Bodies in a plain wave now: what the stream would send in wave_seconds.
func wave_size(run: RaidRun) -> float:
	var rate: float = run.spawner.stream_rate(run.threat.value) * run.difficulty.spawn_scale
	return rate * def.wave_seconds


## For each side that was warned of, the way that is nearest to it now.
func _same_ways(ways: Array[WaveWay], angles: PackedFloat32Array = _angles) -> Array[WaveWay]:
	var used: Array[WaveWay] = []
	for angle: float in angles:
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
		_standing = swarm.gait.enlisted_count(swarm.count) + _pour.size() + _beside.size() + _late
	return _standing
