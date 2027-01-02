class_name RaidMachines
extends RefCounted
## The hulk's machines in the raid (DESIGN §8, Draft 86): steps their beats and
## hurts what is in them, creatures and you alike. They look at nothing. A
## machine hurts creatures only near the screen, so nothing dies where you cannot
## see it, but its beat never stops. A creature is hit if its body touches; you
## only if your middle is inside. No scene: RaidLevel gives you your damage and
## plays the cues.

## Creatures are hurt this far past the edge of the screen.
const MARGIN := 64.0
## You hear a machine from this far.
const HEARING := 700.0
## A body the hauler did not kill slides off the rail this fast.
const SLIDE := 600.0
## The blades leave a body alone for this share of a turn once they hit it.
const SWEPT_SHARE := 0.4
## The swish comes this long before the blades pass you, if they come this near.
const SWISH_SECONDS := 0.35
const SWISH_REACH := 90.0
## Plants are cut in steps this long along the blades.
const MOW_STEP := 20.0
## How many of the creatures hit the bolt may go on from.
const MOST_FROM := 48
const CUES: Dictionary[String, Array] = {
	MachineDef.HAULER: [&"hauler_horn", &"hauler_pass"],
	MachineDef.FIRE_PIPE: [&"fire_tell", &"fire_vent"],
	MachineDef.ARC_COIL: [&"coil_charge", &"coil_zap"],
	MachineDef.MAW: [&"maw_tell", &"maw_bite"],
	MachineDef.BOOM: [&"boom_pass", &"boom_pass"],
}

var machines: Array[MachineRun] = []
var seconds: float = 0.0
## This step's damage to you and by what, and how it throws you. The caller
## clears them (clear_events).
var hurts: Array[float] = []
var hurt_by := PackedStringArray()
var shove := Vector2.ZERO
var cues: Array[StringName] = []
var cue_at := PackedVector2Array()
## From and to of each spark of the last bolt, and when it struck (the view).
var sparks := PackedVector2Array()
var sparked_at: float = -INF
var kills: int = 0
## What grows here; the boom mows it. Null where nothing does.
var greenery: Greenery

var _near := PackedInt32Array()


func _init(sites: Array[MachineSite], defs: Dictionary[String, MachineDef]) -> void:
	for site: MachineSite in sites:
		if defs.has(site.id):
			machines.append(MachineRun.new(site, defs[site.id]))


## The coils and the booms' posts are solid. Call before the flow fields are built.
func block(grid: RoomGrid) -> void:
	for run: MachineRun in machines:
		if is_solid(run.def.id):
			for cell: Vector2i in cells_of(run.site.box):
				grid.set_solid(cell, true)


static func is_solid(id: String) -> bool:
	return id == MachineDef.ARC_COIL or id == MachineDef.BOOM


func name_sources(shots: ProjectileSim) -> void:
	for run: MachineRun in machines:
		run.source = shots.number_for(kill_id(run.def.id))


## The coil or post at `cell`, or an empty box.
func solid_at(cell: Vector2i) -> Rect2:
	for run: MachineRun in machines:
		if is_solid(run.def.id) and run.site.box.has_point(cell):
			return run.area
	return Rect2()


static func cells_of(box: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			cells.append(Vector2i(x, y))
	return cells


## What kills by machine `id` are put down to. Not the bare id: a gun is called
## the Maw too.
static func kill_id(id: String) -> String:
	return "machine_" + id


## The machine behind a kill, or "" for anything else.
static func of_kill(id: String) -> String:
	return id.trim_prefix("machine_") if id.begins_with("machine_") else ""


func step(
	delta: float,
	swarm: SwarmSim,
	grid: RoomGrid,
	shots: ProjectileSim,
	enemy_shots: EnemyShotSim,
	player: Vector2,
	screen: Rect2,
) -> void:
	seconds += delta
	var seen: Rect2 = screen.grow(MARGIN)
	for run: MachineRun in machines:
		var fresh: bool = run.clock.at(seconds)
		if run.def.turns():
			_swing(run, delta, swarm, player, seen)
			continue
		if fresh:
			_begin(run, player)
		if not run.is_on():
			continue
		_hit_player(run, delta, player)
		if not run.area.grow(run.def.radius).intersects(seen):
			continue
		swarm.hit_source = run.source
		_hit_swarm(run, delta, swarm, grid, seen)
		swarm.hit_source = 0
		if run.def.id == MachineDef.HAULER:
			shots.stop_in(run.danger())
			enemy_shots.stop_in(run.danger())


## The boom: its blades hurt you and the swarm once each time they pass, and mow
## what grows. Like the rest, it cuts only near the screen.
func _swing(run: MachineRun, delta: float, swarm: SwarmSim, player: Vector2, seen: Rect2) -> void:
	_swish(run, delta, player)
	run.player_wait = maxf(run.player_wait - delta, 0.0)
	if run.player_wait <= 0.0 and run.reaches(player, 0.0):
		run.player_wait = run.def.period * SWEPT_SHARE
		hurts.append(run.def.player_damage)
		hurt_by.append(run.def.id)
		shove = run.arm_way() * run.def.shove
	if not run.area.grow(run.def.radius).intersects(seen):
		return
	swarm.hit_source = run.source
	swarm.hit_how = GoreSplats.How.SLASH
	for i: int in _touching(run, swarm, seen):
		var id: int = swarm.ids[i]
		if seconds - run.swept.get(id, -INF) < run.def.period * SWEPT_SHARE:
			continue
		run.swept[id] = seconds
		swarm.damage(i, run.def.enemy_damage * swarm.health_scale, run.arm_way())
		swarm.knock(i, run.arm_way() * run.def.shove)
	swarm.hit_how = GoreSplats.How.SHOT
	swarm.hit_source = 0
	_mow(run, seen)


func _mow(run: MachineRun, seen: Rect2) -> void:
	if greenery == null:
		return
	var out: float = run.def.inner
	while out <= run.def.radius:
		var at: Vector2 = run.middle + run.arm() * out
		if seen.has_point(at):
			greenery.mow(at, run.def.blade * 0.5)
		out += MOW_STEP


## Just before the blades come past you.
func _swish(run: MachineRun, delta: float, player: Vector2) -> void:
	var off: float = player.distance_to(run.middle)
	if off > run.def.radius + SWISH_REACH:
		return
	var to_go: float = fposmod((player - run.middle).angle() - run.arm().angle(), TAU)
	var due: float = SWISH_SECONDS / run.def.period * TAU
	if to_go <= due and to_go > due - delta / run.def.period * TAU:
		cues.append(CUES[run.def.id][0])
		cue_at.append(run.middle + (player - run.middle).limit_length(run.def.radius))


## A new part of the beat: its cue, if you can hear it.
func _begin(run: MachineRun, player: Vector2) -> void:
	if run.clock.state == MachineClock.State.QUIET:
		return
	run.begin_beat()
	var closest: Vector2 = player.clamp(run.area.position, run.area.end)
	if closest.distance_to(player) > HEARING:
		return
	cues.append(CUES[run.def.id][0 if run.clock.state == MachineClock.State.TELL else 1])
	cue_at.append(closest)


func _hit_player(run: MachineRun, delta: float, player: Vector2) -> void:
	run.player_wait = maxf(run.player_wait - delta, 0.0)
	if run.player_wait > 0.0 or run.hit_player or not run.reaches(player, 0.0):
		return
	hurts.append(run.def.player_damage)
	hurt_by.append(run.def.id)
	if run.def.player_every > 0.0:
		run.player_wait = run.def.player_every
	else:
		run.hit_player = true
	if run.def.shove > 0.0:
		var round: bool = run.def.radius > 0.0
		shove = (run.outward(player) if round else run.off_rail(player)) * run.def.shove


func _hit_swarm(
	run: MachineRun,
	delta: float,
	swarm: SwarmSim,
	grid: RoomGrid,
	seen: Rect2,
) -> void:
	match run.def.id:
		MachineDef.HAULER:
			_run_over(run, delta, swarm, grid, seen)
		MachineDef.FIRE_PIPE:
			_burn(run, swarm, seen)
		MachineDef.ARC_COIL:
			_strike(run, swarm, seen)
		MachineDef.MAW:
			for i: int in _touching(run, swarm, seen):
				_hurt_once(run, i, swarm, run.outward(swarm.positions[i]) * -1.0)


## Everything the car touches is hit once a pass; what lives slides off the rail.
func _run_over(run: MachineRun, delta: float, swarm: SwarmSim, grid: RoomGrid, seen: Rect2) -> void:
	var ahead: Vector2 = (Vector2.DOWN if run.site.vertical else Vector2.RIGHT) * run.way()
	swarm.hit_how = GoreSplats.How.BLAST
	for i: int in _touching(run, swarm, seen):
		var at: Vector2 = swarm.positions[i]
		_hurt_once(run, i, swarm, ahead)
		if swarm.health[i] > 0.0:
			var aside: Vector2 = run.off_rail(at) * SLIDE * delta
			swarm.positions[i] = GridMover.move(grid, at, aside, swarm.radius_of(i), false)
	swarm.hit_how = GoreSplats.How.SHOT


## So much for every `enemy_every` that has gone by, and it goes on burning.
func _burn(run: MachineRun, swarm: SwarmSim, seen: Rect2) -> void:
	var due: int = floori(run.clock.since / run.def.enemy_every) + 1 - run.enemy_ticks
	if due <= 0:
		return
	run.enemy_ticks += due
	for i: int in _touching(run, swarm, seen):
		swarm.status.ignite(
			i,
			run.def.burn_dps * swarm.health_scale,
			run.def.burn_seconds,
			run.source,
		)
		swarm.wear_down(i, run.def.enemy_damage * swarm.health_scale * due)


## One bolt a beat: all in the ring, then on from body to body.
func _strike(run: MachineRun, swarm: SwarmSim, seen: Rect2) -> void:
	if run.enemy_ticks > 0:
		return
	run.enemy_ticks = 1
	if sparked_at < seconds:
		sparks.clear()
	sparked_at = seconds
	var struck: Array[Vector2] = [] # x: how far from the coil, y: index.
	for i: int in _touching(run, swarm, seen):
		struck.append(Vector2(swarm.positions[i].distance_to(run.middle), i))
		_spark(run, i, run.middle, swarm)
	# On from the outermost, which are the ones with bodies beyond them.
	struck.sort()
	struck.reverse()
	var from := PackedInt32Array()
	for entry: Vector2 in struck.slice(0, MOST_FROM):
		from.append(int(entry.y))
	var jumps: int = 0
	var next: int = 0
	while next < from.size() and jumps < run.def.most_jumps:
		var at: Vector2 = swarm.positions[from[next]]
		next += 1
		for j: int in _around(at, run.def.jump, swarm, seen):
			if jumps >= run.def.most_jumps:
				break
			if not run.hit.has(swarm.ids[j]):
				_spark(run, j, at, swarm)
				from.append(j)
				jumps += 1


func _spark(run: MachineRun, i: int, from: Vector2, swarm: SwarmSim) -> void:
	sparks.append(from)
	sparks.append(swarm.positions[i])
	_hurt_once(run, i, swarm, from.direction_to(swarm.positions[i]))


func _hurt_once(run: MachineRun, i: int, swarm: SwarmSim, direction: Vector2) -> void:
	if run.hit.has(swarm.ids[i]):
		return
	run.hit[swarm.ids[i]] = true
	swarm.damage(i, run.def.enemy_damage * swarm.health_scale, direction)


## Live creatures in the machine now, near the screen.
func _touching(run: MachineRun, swarm: SwarmSim, seen: Rect2) -> PackedInt32Array:
	var reach: float = run.def.radius
	var at: Vector2 = run.middle
	if reach <= 0.0:
		var box: Rect2 = run.danger()
		at = box.get_center()
		reach = box.size.length() * 0.5
	var found := PackedInt32Array()
	for i: int in _around(at, reach, swarm, seen):
		if run.reaches(swarm.positions[i], swarm.radius_of(i)):
			found.append(i)
	return found


## Live creatures whose bodies come within `reach` of `at`, near the screen.
func _around(at: Vector2, reach: float, swarm: SwarmSim, seen: Rect2) -> PackedInt32Array:
	_near.clear()
	swarm.buckets.query(at, reach + swarm.max_radius(), _near)
	var found := PackedInt32Array()
	for i: int in _near:
		if i >= swarm.count or swarm.health[i] <= 0.0 or not seen.has_point(swarm.positions[i]):
			continue
		if swarm.positions[i].distance_to(at) <= reach + swarm.radius_of(i):
			found.append(i)
	return found


func clear_events() -> void:
	hurts.clear()
	hurt_by.clear()
	shove = Vector2.ZERO
	cues.clear()
	cue_at.clear()


## Which machines this hulk has, for the run log: "maw:2 hauler:1".
func words() -> String:
	var counts: Dictionary[String, float] = { }
	for run: MachineRun in machines:
		counts[run.def.id] = counts.get(run.def.id, 0.0) + 1.0
	return RunTally.words(counts)
