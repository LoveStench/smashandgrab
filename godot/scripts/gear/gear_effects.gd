class_name GearEffects
extends RefCounted
## What the build lines on worn gear do in a raid (DESIGN §7, Draft 76), beside
## the plain numbers in RaidGear. Scene-free, like PickEffects: the raid steps it
## once a tick, after the guns and before their blasts are applied, and plays
## `cues`. Its shots and blasts go through the guns' own simulations.

const FIRE := "ff8a3c"
const DASH := "9fd3e6"
const BLOOD := Color("e0485e")
const RAM_REACH := 26.0
const RAM_KNOCK := 120.0
const TRAIL_RADIUS := 24.0
const TRAIL_SECONDS := 2.0
## Pixels between two fires of a dash.
const TRAIL_STEP := 24.0
const LANDING_RADIUS := 58.0
const POP_RADIUS := 34.0
## Caps per tick: a burning crowd must not go off all at once.
const MOST_POPS := 12
const MOST_CATCH_CUES := 3
const GUARD_RING := 16.0

var gear: RaidGear
var barrel := Barrel.new()
var cues: Array[StringName] = []
var cue_at := PackedVector2Array()

var _dashing: bool = false
var _last_fire := Vector2.INF
var _rammed := PackedInt32Array()
var _pop: WeaponDef
var _trail: WeaponDef
var _landing: WeaponDef
var _riposte: WeaponDef


func _init(worn: RaidGear) -> void:
	gear = worn
	_pop = _gun("pop", FIRE, "fire_pop")
	_trail = _gun("trail", FIRE, "small_blast")
	_trail.puddle_radius = TRAIL_RADIUS
	_trail.puddle_seconds = TRAIL_SECONDS
	_trail.puddle_dps = gear.stats.total("trail")
	_landing = _gun("thump", DASH, "dash_land")
	_riposte = _gun("riposte", FIRE, "small_blast")
	_riposte.damage = gear.stats.total("riposte")
	_riposte.projectile_speed = 520.0
	_riposte.max_range = 600.0
	_riposte.shot_radius = 5.0
	_riposte.pierce = 2


## Sets what the lines change for good: the slash and how creatures burn.
func put_on(melee: MeleeAttack, status: SwarmStatus) -> void:
	var stats: GearStats = gear.stats
	melee.reach_scale = 1.0 + stats.total("reach")
	melee.kill_haste = stats.total("again")
	status.light_chance = stats.total("light")
	status.burn_damage = 1.0 + stats.total("hot")
	status.burn_time = 1.0 + stats.total("long")
	status.fuel = 1.0 + stats.total("fuel")
	status.spread_chance = stats.total("spread")
	status.keeps_burnt = stats.total("pop") > 0.0


func step(delta: float, rig: GunRig, swarm: SwarmSim, at: Vector2, state: PlayerState) -> void:
	_dash(rig, swarm, at, state)
	_fly(delta, swarm)
	_hasten(rig, swarm.deaths.size(), at, state)
	_pop_burnt(rig, swarm.status)
	_report_fire(rig, swarm.status)


## A swing hit `hits` and killed `kills`. Returns the health it gives back.
func on_slash(rig: GunRig, at: Vector2, hits: int, kills: int) -> float:
	if hits <= 0:
		return 0.0
	if kills > 0 and gear.stats.total("again") > 0.0:
		_cue(&"slash_quick", at)
	if gear.on_slash():
		rig.fx.ring(at, GUARD_RING, BLOOD)
		_cue(&"guard_up", at)
	var healed: float = gear.slash_heal(hits)
	if healed > 0.0:
		_cue(&"slash_drink", at)
	return healed


## Bullets the slash just cut fly back along `aim`.
func send_back(cut: PackedVector2Array, aim: Vector2, rig: GunRig) -> void:
	if _riposte.damage <= 0.0:
		return
	for k: int in cut.size():
		var spread: float = (k - (cut.size() - 1) * 0.5) * 0.12
		if rig.shots.fire(cut[k], aim.rotated(spread), _riposte, 1):
			_cue(&"shot_return", cut[k])


func clear_cues() -> void:
	cues.clear()
	cue_at.clear()


func _cue(id: StringName, at: Vector2) -> void:
	cues.append(id)
	cue_at.append(at)


func _dash(rig: GunRig, swarm: SwarmSim, at: Vector2, state: PlayerState) -> void:
	var dashing: bool = state.is_dashing()
	if dashing:
		_leave_fire(rig, at)
		_ram(swarm, at, state.dash_direction)
	elif _dashing:
		_land(rig, at)
	_dashing = dashing


func _leave_fire(rig: GunRig, at: Vector2) -> void:
	if _trail.puddle_dps <= 0.0 or _last_fire.distance_to(at) < TRAIL_STEP:
		return
	if _last_fire == Vector2.INF:
		_cue(&"pick_fire", at)
	_last_fire = at
	rig.puddles.add(at, _trail)


func _ram(swarm: SwarmSim, at: Vector2, way: Vector2) -> void:
	var thrown: float = gear.stats.total("barrel")
	var amount: float = gear.stats.total("ram") + thrown
	if amount <= 0.0:
		return
	if thrown > 0.0:
		var bodies: float = thrown if gear.stats.total("charge") > 0.0 else 0.0
		for hit: Vector2 in barrel.sweep(swarm, at, way, amount, bodies, _rammed):
			_cue(&"pick_ram", hit)
		return
	for hit: Vector2 in DashRam.sweep(swarm, at, RAM_REACH, amount, RAM_KNOCK, _rammed):
		_cue(&"pick_ram", hit)


## The bodies thrown by the dash, and what they hit.
func _fly(delta: float, swarm: SwarmSim) -> void:
	barrel.step(delta, swarm)
	for at: Vector2 in barrel.hits:
		_cue(&"barrel_body", at)
	barrel.hits.clear()


func _land(rig: GunRig, at: Vector2) -> void:
	_last_fire = Vector2.INF
	_rammed.clear()
	if gear.stats.total("thump") > 0.0:
		rig.shots.burst(at, _landing, LANDING_RADIUS, gear.stats.total("thump"))
	if gear.stats.total("slick") > 0.0:
		rig.fx.ring(at, GUARD_RING, Color(DASH))
		_cue(&"guard_up", at)


## Kills in or just after a dash bring the next one closer.
func _hasten(rig: GunRig, kills: int, at: Vector2, state: PlayerState) -> void:
	var share: float = gear.stats.total("wind")
	if share <= 0.0 or kills <= 0 or not gear.is_after_dash():
		return
	if state.hasten_dash(share * kills):
		rig.fx.ring(at, GUARD_RING * 1.5, Color(DASH))
		_cue(&"dash_ready", at)


func _pop_burnt(rig: GunRig, status: SwarmStatus) -> void:
	for k: int in mini(status.burnt_at.size(), MOST_POPS):
		rig.shots.burst(status.burnt_at[k], _pop, POP_RADIUS, gear.stats.total("pop"))
	status.burnt_at.clear()


## Creatures set alight, and fire that jumped.
func _report_fire(rig: GunRig, status: SwarmStatus) -> void:
	for k: int in mini(status.lit_at.size(), MOST_CATCH_CUES):
		_cue(&"fire_catch", status.lit_at[k])
	status.lit_at.clear()
	for k: int in range(0, status.fire_jumps.size(), 2):
		var from: Vector2 = status.fire_jumps[k]
		var to: Vector2 = status.fire_jumps[k + 1]
		rig.fx.line(PackedVector2Array([from, to]), 2.0, Color(FIRE), 0.2)
		_cue(&"fire_jump", to)
	status.fire_jumps.clear()


## A line as a gun, so its shots and blasts can use the guns' simulations.
static func _gun(line: String, colour: String, cue: String) -> WeaponDef:
	var gun := WeaponDef.new()
	gun.id = "gear_" + line
	gun.colour = colour
	gun.blast_cue = cue
	gun.is_effect = true
	return gun
