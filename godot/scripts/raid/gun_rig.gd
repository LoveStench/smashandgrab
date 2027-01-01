class_name GunRig
extends RefCounted
## Everything a player gun does besides plain shots (Draft 53), scene-free:
## strikes that land at once, thrown shells, puddles, mines, turrets, bolts
## stuck in big creatures, and feeding. Blasts go through ProjectileSim's list,
## so the raid applies them all in one place. What happened is left in `cues`
## and `fx` for the raid and GunView.

const MAX_BOLTS := 8
const BOMBLET_RING := Vector2(32.0, 52.0)
const BOMBLET_FLIGHT := Vector2(0.25, 0.45)
## A beam or string stays drawn this long after its last tick.
const HOLD_SECONDS := 0.14
const FIZZLE_LENGTH := 46.0

var shots: ProjectileSim
var lobs := LobSim.new()
var puddles := PuddleSim.new()
var gadgets: GadgetSim
var fx := GunFx.new()
var fed := FedMeter.new()
var blade := BladeCombo.new()
## Cues to play, and where (the raid clears them).
var cues: Array[StringName] = []
var cue_at := PackedVector2Array()
## Health the gun has drunk since take_health().
var health_due: float = 0.0
## How fast flesh guns go hungry (1 as normal; mods slow it).
var hunger: float = 1.0
## The beam being held: how long until it goes out, its gun and its length.
var beam_left: float = 0.0
var beam_gun: WeaponDef
var beam_length: float = 0.0
## Ids of the creatures the strings hold, and how long until they let go.
var tethered := PackedInt32Array()
var tether_left: float = 0.0
## Bolts stuck in big creatures: whose id, where on it, which way they point.
var bolt_ids := PackedInt32Array()
var bolt_at := PackedVector2Array()
var bolt_along := PackedVector2Array()
var bolt_left := PackedFloat32Array()

var _bolt_guns: Array[WeaponDef] = []
var _rng := RandomNumberGenerator.new()


func _init(projectiles: ProjectileSim, rng_seed: int) -> void:
	shots = projectiles
	gadgets = GadgetSim.new(rng_seed + 1)
	_rng.seed = rng_seed


## Fires `gun` (not a plain shots gun) from `muzzle`; `target` is the cursor.
func fire(
	gun: WeaponDef,
	muzzle: Vector2,
	aim: Vector2,
	target: Vector2,
	grid: RoomGrid,
	swarm: SwarmSim,
) -> void:
	swarm.hit_source = shots.source_of(gun)
	match gun.mode:
		"cone" when gun.stab_every > 0:
			_swing_blade(gun, muzzle, aim, grid, swarm)
		"cone":
			_fire_cone(gun, muzzle, aim, grid, swarm)
		"line":
			_fire_line(gun, muzzle, aim, grid, swarm)
		"chain":
			_fire_chain(gun, muzzle, aim, grid, swarm)
		"tether":
			_fire_tether(gun, muzzle, grid, swarm)
		"lob":
			_throw(gun, muzzle, target, grid)
	swarm.hit_source = 0


## Steps what is in the air, on the floor and stuck in creatures. Call after
## the projectiles and before their blasts are applied.
func step(delta: float, grid: RoomGrid, swarm: SwarmSim) -> void:
	fed.tick(delta * hunger)
	fx.step(delta)
	blade.step(delta)
	beam_left = maxf(beam_left - delta, 0.0)
	tether_left = maxf(tether_left - delta, 0.0)
	_split_rockets(grid)
	_take_bolts()
	_step_bolts(delta, swarm)
	lobs.step(delta)
	_land(grid)
	gadgets.step(delta, swarm, grid, shots)
	for at: Vector2 in gadgets.fired_at:
		_cue(&"turret_fire", at)
	gadgets.fired_at.clear()
	puddles.step(delta, swarm, shots)
	_report_status(swarm)


## A creature died to gun number `source`: flesh guns eat. Returns the gun, or
## null for anything else.
func on_kill(source: int, creature: EnemyDef) -> WeaponDef:
	var gun: WeaponDef = shots.gun_defs[source]
	if gun != null and gun.flesh:
		fed.feed(creature.is_big())
	return gun


## The health drunk since last asked.
func take_health() -> float:
	var due: float = health_due
	health_due = 0.0
	return due


func clear_cues() -> void:
	cues.clear()
	cue_at.clear()


func clear() -> void:
	lobs.clear()
	puddles.clear()
	gadgets.clear()
	fx.clear()
	fed.clear()
	blade.clear()
	clear_cues()
	tethered.clear()
	health_due = 0.0
	beam_left = 0.0
	while not bolt_ids.is_empty():
		_remove_bolt(0)


func _cue(id: StringName, at: Vector2) -> void:
	cues.append(id)
	cue_at.append(at)


func _mark(gun: WeaponDef, hits: PackedInt32Array, swarm: SwarmSim) -> void:
	for j: int in hits:
		swarm.status.struck(j, gun, swarm.hit_source, swarm.positions[j])
		shots.enemy_hits.append(swarm.positions[j])


func _fire_cone(
	gun: WeaponDef,
	muzzle: Vector2,
	aim: Vector2,
	grid: RoomGrid,
	swarm: SwarmSim,
) -> void:
	var hits: PackedInt32Array = GunStrikes.cone(swarm, grid, muzzle, aim, gun, shots.damage_scale)
	_mark(gun, hits, swarm)
	if not hits.is_empty():
		health_due += gun.heal_on_hit
	if gun.stab_every == 0:
		fx.arc(muzzle, gun.max_range, aim.angle(), deg_to_rad(gun.arc_degrees) * 0.5, gun.tint())
	_hit_wall(muzzle, GunStrikes.wall_along(grid, muzzle, aim, gun.max_range), aim, gun, grid)


## One way, back the other, then a stab through everything in a line.
func _swing_blade(
	gun: WeaponDef,
	muzzle: Vector2,
	aim: Vector2,
	grid: RoomGrid,
	swarm: SwarmSim,
) -> void:
	blade.swing(gun, aim)
	swarm.hit_how = GoreSplats.How.SLASH
	if blade.stabbing:
		var end: Vector2 = GunStrikes.wall_along(grid, muzzle, aim, gun.stab_reach)
		var scale: float = shots.damage_scale * gun.stab_scale
		var stopped := PackedVector2Array()
		_mark(gun, GunStrikes.line(swarm, muzzle, end, gun, scale, stopped), swarm)
		if stopped.is_empty():
			_hit_wall(muzzle, end, aim, gun, grid)
		_cue(&"tail_blade_stab", muzzle)
	else:
		_fire_cone(gun, muzzle, aim, grid, swarm)
	swarm.hit_how = GoreSplats.How.SHOT


func _fire_line(
	gun: WeaponDef,
	muzzle: Vector2,
	aim: Vector2,
	grid: RoomGrid,
	swarm: SwarmSim,
) -> void:
	var path := PackedVector2Array([muzzle])
	var way: Vector2 = aim
	for leg: int in gun.wall_bounces + 1:
		var from: Vector2 = path[leg]
		var end: Vector2 = GunStrikes.wall_along(grid, from, way, gun.max_range)
		var stopped := PackedVector2Array()
		_mark(gun, GunStrikes.line(swarm, from, end, gun, shots.damage_scale, stopped), swarm)
		if not stopped.is_empty():
			path.append(stopped[0])
			break
		_hit_wall(from, end, way, gun, grid)
		path.append(end)
		if not grid.is_solid_at(end):
			break
		var turned: Vector2 = GunStrikes.turned_back(grid, end, way)
		path[leg + 1] = end - way * GunStrikes.LINE_STEP
		way = turned
	if gun.charge_seconds > 0.0:
		fx.line(path, gun.line_width, gun.tint(), 0.4)
		return
	beam_left = HOLD_SECONDS
	beam_gun = gun
	beam_length = muzzle.distance_to(path[1])


## A strike that reaches a wall hurts a container there.
func _hit_wall(from: Vector2, at: Vector2, aim: Vector2, gun: WeaponDef, grid: RoomGrid) -> void:
	if from != at and grid.is_solid_at(at):
		shots.wall_hits.append(at)
		shots.wall_hit_damage.append(gun.damage * shots.damage_scale)
		shots.wall_hit_directions.append(aim)


func _fire_chain(
	gun: WeaponDef,
	muzzle: Vector2,
	aim: Vector2,
	grid: RoomGrid,
	swarm: SwarmSim,
) -> void:
	var hits: PackedInt32Array = GunStrikes.chain(swarm, grid, muzzle, aim, gun, shots.damage_scale)
	_mark(gun, hits, swarm)
	var from: Vector2 = muzzle
	for j: int in hits:
		_spark(from, swarm.positions[j], gun.tint())
		from = swarm.positions[j]
	if not hits.is_empty() and gun.bomblet_radius > 0.0:
		shots.burst(from, gun, gun.bomblet_radius, gun.bomblet_damage)
	if hits.is_empty():
		var end: Vector2 = GunStrikes.wall_along(grid, muzzle, aim, FIZZLE_LENGTH)
		_spark(muzzle, end, gun.tint())
		_hit_wall(muzzle, end, aim, gun, grid)


func _spark(from: Vector2, to: Vector2, colour: Color) -> void:
	var path := PackedVector2Array([from])
	for k: int in range(1, 4):
		var wobble := Vector2(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-7.0, 7.0))
		path.append(from.lerp(to, k / 4.0) + wobble)
	path.append(to)
	fx.line(path, 2.4, colour, 0.17)


func _fire_tether(gun: WeaponDef, muzzle: Vector2, grid: RoomGrid, swarm: SwarmSim) -> void:
	var hits: PackedInt32Array = GunStrikes.tether(swarm, grid, muzzle, gun, shots.damage_scale)
	_mark(gun, hits, swarm)
	tethered.clear()
	for j: int in hits:
		tethered.append(swarm.ids[j])
	tether_left = HOLD_SECONDS


func _throw(gun: WeaponDef, muzzle: Vector2, target: Vector2, grid: RoomGrid) -> void:
	var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * gun.scatter
	var to: Vector2 = GrenadeSim.landing_point(grid, muzzle, target + off, gun.max_range)
	lobs.throw(muzzle, to, gun, gun.flight_seconds, false)


func _land(grid: RoomGrid) -> void:
	for k: int in lobs.landed_at.size():
		var at: Vector2 = lobs.landed_at[k]
		var gun: WeaponDef = lobs.landed_guns[k]
		if lobs.landed_small[k] == 1:
			shots.burst(at, gun, gun.bomblet_radius, gun.bomblet_damage)
			continue
		match gun.payload:
			"puddle":
				puddles.add(at, gun)
				_cue(&"puddle_splat", at)
			"mine":
				gadgets.add(at, gun, shots)
				_cue(&"mine_set", at)
			"turret":
				gadgets.add(at, gun, shots)
				_cue(&"turret_set", at)
			_:
				shots.burst(at, gun, gun.blast_radius, gun.damage)
				_scatter_bomblets(gun, at, grid)
	lobs.clear_landed()


func _scatter_bomblets(gun: WeaponDef, at: Vector2, grid: RoomGrid) -> void:
	for k: int in gun.bomblets:
		var way := Vector2.from_angle(TAU * k / gun.bomblets + _rng.randf_range(-0.2, 0.2))
		var reach: float = _rng.randf_range(BOMBLET_RING.x, BOMBLET_RING.y)
		var to: Vector2 = GrenadeSim.landing_point(grid, at, at + way * reach, reach)
		var flight: float = _rng.randf_range(BOMBLET_FLIGHT.x, BOMBLET_FLIGHT.y)
		lobs.throw(at, to, gun, flight, true)


## Rockets with a Cluster warhead throw out their bombs where they burst.
func _split_rockets(grid: RoomGrid) -> void:
	for k: int in shots.cluster_at.size():
		_scatter_bomblets(shots.cluster_guns[k].bomblet(), shots.cluster_at[k], grid)
	shots.cluster_at.clear()
	shots.cluster_guns.clear()


func _take_bolts() -> void:
	for k: int in shots.stuck_ids.size():
		if bolt_ids.size() >= MAX_BOLTS:
			_remove_bolt(0)
		var gun: WeaponDef = shots.stuck_guns[k]
		bolt_ids.append(shots.stuck_ids[k])
		bolt_at.append(shots.stuck_at[k])
		bolt_along.append(shots.stuck_along[k])
		bolt_left.append(gun.stick_seconds)
		_bolt_guns.append(gun)
		_cue(&"bolt_stick", Vector2.INF)
	shots.stuck_ids.clear()
	shots.stuck_at.clear()
	shots.stuck_along.clear()
	shots.stuck_sources.clear()
	shots.stuck_guns.clear()


func _step_bolts(delta: float, swarm: SwarmSim) -> void:
	for k: int in range(bolt_ids.size() - 1, -1, -1):
		bolt_left[k] -= delta
		var host: int = swarm.index_of_id(bolt_ids[k])
		if host < 0:
			_remove_bolt(k)
		elif bolt_left[k] <= 0.0:
			var gun: WeaponDef = _bolt_guns[k]
			swarm.hit_source = shots.source_of(gun)
			swarm.damage(host, gun.stick_damage * shots.damage_scale, bolt_along[k])
			swarm.hit_source = 0
			var at: Vector2 = swarm.positions[host] + bolt_at[k]
			shots.burst(at, gun, gun.blast_radius, gun.stick_blast_damage)
			_remove_bolt(k)


func _remove_bolt(k: int) -> void:
	bolt_ids.remove_at(k)
	bolt_at.remove_at(k)
	bolt_along.remove_at(k)
	bolt_left.remove_at(k)
	_bolt_guns.remove_at(k)


func _report_status(swarm: SwarmSim) -> void:
	for at: Vector2 in swarm.status.pinned_at:
		_cue(&"nail_pin", at)
	var jumps: PackedVector2Array = swarm.status.jumps
	for k: int in range(0, jumps.size(), 2):
		fx.line(PackedVector2Array([jumps[k], jumps[k + 1]]), 2.0, GunView.PLAGUE, 0.25)
		_cue(&"plague_jump", jumps[k + 1])
	swarm.status.clear_events()
	if fed.just_grew:
		fed.just_grew = false
		_cue(&"gun_fed", Vector2.INF)
