class_name PickEffects
extends RefCounted
## What the picked power-ups do (DESIGN §4, Draft 68). Scene-free: the raid
## scene steps it once a tick, after the guns and before their blasts are
## applied, and reads `cues`, `health_due` and `raging`. Damage grows with the
## hulk's toughness, so a power-up is as good on a hard hulk as on an easy one.

const LIVE_WIRE := Color("7fe0ff")
const FIRE := "ff8a3c"
## Caps per tick, so one big blast cannot fill the air.
const MOST_ARCS := 2
const MOST_BLASTS := 3
const MOST_THROWS := 4
## Splinters leave this many shots free for your own gun.
const SHOTS_KEPT := 160
## Pixels between two fires of a dash.
const FIRE_STEP := 26.0
const RAM_KNOCK := 620.0

var picks: RunPicks
## Cues to play and where (the caller clears them).
var cues: Array[StringName] = []
var cue_at := PackedVector2Array()
## Health to give back since take_health().
var health_due: float = 0.0
## nothing_to_lose is on; `changed` is set when that turned this tick.
var raging: bool = false
var changed: bool = false

var _guns: Dictionary[String, WeaponDef] = { }
var _hits: int = 0
var _kills: int = 0
var _bits_seen: int = -1
var _bits_banked: int = 0
var _last_fire := Vector2.INF
var _rammed := PackedInt32Array()
var _near := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _init(run_picks: RunPicks, rng_seed: int) -> void:
	picks = run_picks
	_rng.seed = rng_seed


## `dashing` and `at` are the player's; `bits` what they carry; `health` their
## share of full health.
func step(
	rig: GunRig,
	swarm: SwarmSim,
	grid: RoomGrid,
	at: Vector2,
	dashing: bool,
	bits: int,
	health: float,
) -> void:
	_dash(rig, swarm, at, dashing)
	_arc(rig, swarm, grid)
	_answer_kills(rig, swarm)
	_pay_back(bits)
	var now: bool = picks.held("nothing_to_lose") > 0 and health > 0.0
	now = now and health <= picks.rules.pick("nothing_to_lose").below
	changed = now != raging
	raging = now
	if changed and now:
		_cue(&"pick_rage", at)


## Extra damage and fire rate, as shares.
func rage_bonus() -> float:
	return picks.amount("nothing_to_lose") if raging else 0.0


## Seconds added to the slash's cutting window.
func cut_bonus() -> float:
	var held: int = picks.held("return_to_sender")
	return picks.rules.pick("return_to_sender").seconds * held if held > 0 else 0.0


## Bullets the slash just cut fly back along `aim`.
func send_back(cut: PackedVector2Array, aim: Vector2, rig: GunRig, swarm: SwarmSim) -> void:
	if picks.held("return_to_sender") <= 0:
		return
	for k: int in cut.size():
		var spread: float = (k - (cut.size() - 1) * 0.5) * 0.12
		if rig.shots.fire(cut[k], aim.rotated(spread), _gun("return_to_sender", swarm), 1):
			_cue(&"shot_return", cut[k])


func take_health() -> float:
	var due: float = health_due
	health_due = 0.0
	return due


func clear_cues() -> void:
	cues.clear()
	cue_at.clear()


func _cue(id: StringName, at: Vector2) -> void:
	cues.append(id)
	cue_at.append(at)


## Fire behind a dash, and everything it runs into thrown aside, once each.
func _dash(rig: GunRig, swarm: SwarmSim, at: Vector2, dashing: bool) -> void:
	if not dashing:
		_last_fire = Vector2.INF
		_rammed.clear()
		return
	if picks.held("hot_heels") > 0 and _last_fire.distance_to(at) >= FIRE_STEP:
		if _last_fire == Vector2.INF:
			_cue(&"pick_fire", at)
		_last_fire = at
		rig.puddles.add(at, _gun("hot_heels", swarm))
	if picks.held("shoulder_charge") > 0:
		_ram(swarm, at)


func _ram(swarm: SwarmSim, at: Vector2) -> void:
	var pick: PickDef = picks.rules.pick("shoulder_charge")
	_near.clear()
	swarm.buckets.query(at, pick.radius + swarm.max_radius(), _near)
	for j: int in _near:
		if j >= swarm.count or swarm.health[j] <= 0.0 or _rammed.has(swarm.ids[j]):
			continue
		var offset: Vector2 = swarm.positions[j] - at
		if offset.length() > pick.radius + swarm.radius_of(j):
			continue
		_rammed.append(swarm.ids[j])
		var way: Vector2 = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
		swarm.damage(j, picks.amount("shoulder_charge") * swarm.health_scale, way)
		swarm.knock(j, way * RAM_KNOCK)
		_cue(&"pick_ram", swarm.positions[j])


## Every so many hits lightning jumps on from the last one.
func _arc(rig: GunRig, swarm: SwarmSim, grid: RoomGrid) -> void:
	if picks.held("live_wire") <= 0:
		return
	var gun: WeaponDef = _gun("live_wire", swarm)
	var arcs: int = 0
	for at: Vector2 in rig.shots.enemy_hits:
		_hits += 1
		if _hits < picks.rules.pick("live_wire").every or arcs >= MOST_ARCS:
			continue
		_hits = 0
		arcs += 1
		swarm.hit_source = rig.shots.source_of(gun)
		var struck: PackedInt32Array = GunStrikes.chain(swarm, grid, at, Vector2.ZERO, gun, 1.0)
		swarm.hit_source = 0
		var path := PackedVector2Array([at])
		for j: int in struck:
			path.append(swarm.positions[j])
		if path.size() > 1:
			rig.fx.line(path, 3.0, LIVE_WIRE, 0.18)
			_cue(&"pick_arc", at)


func _answer_kills(rig: GunRig, swarm: SwarmSim) -> void:
	var blasts: int = 0
	for k: int in swarm.deaths.size():
		var at: Vector2 = swarm.deaths[k]
		_kills += 1
		if picks.held("chain_reaction") > 0 and blasts < MOST_BLASTS:
			var pick: PickDef = picks.rules.pick("chain_reaction")
			if _kills >= pick.every:
				_kills = 0
				blasts += 1
				var amount: float = picks.amount(pick.id) * swarm.health_scale
				rig.shots.burst(at, _gun(pick.id, swarm), pick.radius, amount)
		if picks.held("bone_splinters") > 0 and k < MOST_THROWS:
			_throw(rig, swarm, at, swarm.death_directions[k])


## Splinters fan out behind the kill, the way the shot was going.
func _throw(rig: GunRig, swarm: SwarmSim, at: Vector2, along: Vector2) -> void:
	var gun: WeaponDef = _gun("bone_splinters", swarm)
	var way: float = along.angle() if along != Vector2.ZERO else _rng.randf() * TAU
	for k: int in picks.rules.pick("bone_splinters").count:
		if rig.shots.capacity - rig.shots.count > SHOTS_KEPT:
			rig.shots.fire(at, Vector2.from_angle(way + _rng.randf_range(-0.9, 0.9)), gun, 9)


## Health for bits picked up. Bits spent do not count against you.
func _pay_back(bits: int) -> void:
	if _bits_seen >= 0 and bits > _bits_seen and picks.held("cash_back") > 0:
		_bits_banked += bits - _bits_seen
	_bits_seen = bits
	var every: int = picks.rules.pick("cash_back").every
	while _bits_banked >= every:
		_bits_banked -= every
		health_due += picks.amount("cash_back")


## The power-up as a gun: its shots, fire and blasts go through the same
## simulations as yours. Made again when it gets stronger.
func _gun(pick_id: String, swarm: SwarmSim) -> WeaponDef:
	var key: String = "%s_%d" % [pick_id, picks.held(pick_id)]
	if _guns.has(key):
		return _guns[key]
	var pick: PickDef = picks.rules.pick(pick_id)
	var gun := WeaponDef.new()
	gun.id = "pick_" + pick_id
	gun.damage = picks.amount(pick_id) * swarm.health_scale
	gun.projectile_speed = 520.0
	gun.max_range = maxf(pick.radius, 100.0)
	gun.shot_radius = 3.0
	gun.targets = pick.count
	gun.jump_reach = pick.radius
	gun.blast_cue = "small_blast"
	gun.colour = FIRE
	if pick_id == "return_to_sender":
		gun.pierce = pick.count
		gun.max_range = 600.0
		gun.shot_radius = 5.0
		gun.knockback = 200.0
	if pick_id == "hot_heels":
		gun.puddle_radius = pick.radius
		# Small creatures die to the first one: the second also burns for longer.
		gun.puddle_seconds = pick.seconds * picks.amount(pick_id) / pick.amount
		gun.burn_seconds = 1.5
		gun.burn_dps = gun.damage
	_guns[key] = gun
	return gun
