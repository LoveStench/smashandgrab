class_name ShoalHer
extends RefCounted
## Her. She stalks, crouches and pounces on where you will be. Miss, and she is
## open for a moment. Land, and you are in her mouth: fire down her throat to be
## spat out, or be bitten. Her hide turns most of a shot; her open mouth does not.
## Take a quarter of her health and she shrieks, loses a hand and goes off to eat,
## bleeding; so she does once she has bitten you, or tires of the hunt. Her health
## does not come back. What she eats slows her for the next hunt.

enum State {
	STALK,
	FEINT,
	CROUCH,
	LEAP,
	HAS,
	OPEN,
	SHRIEK,
	COME, ## On her way to a feast.
	EAT,
	LEAVE,
}

const TURN := 2.4
const TURN_WALKING := 6.0
const TURN_CROUCHED := 7.0
## The share of her speed beyond each of these distances.
const PACES: Array[Vector2] = [Vector2(430, 1.0), Vector2(260, 0.7), Vector2(130, 0.4)]
const CREEP := 0.1
const STRIDE := 55.0
## Her aim locks this long before she leaves the ground.
const LOCK := 0.34
const FLY_NEAR := 0.24
const FLY_FAR := 0.3
const NEAR := 105.0
const FEINT := 0.34
const CLOSE_CALL := 155.0
const MOUTH := 30.0
## You cannot stand nearer her than this.
const BULK := 46.0
const SPIT := 620.0
const SCREAM_REACH := 210.0
const SCREAM := 560.0
## Landing breaks the crates this near.
const CRUSH := 34.0
const FEWEST_TO_WAIT := 5
## Her health goes in this many parts, one for each time she is pushed back.
const PARTS := 4
## Hurt enough this soon after she turns on you, she stays and fights.
const TOO_SOON := 6.0
const LEAVE_PACE := 1.15
const COME_PACE := 0.7
const DRIP := 30.0
const ROUTE_EVERY := 0.1
## Near enough to where she was going.
const THERE := 40.0
## However lost she gets, she is gone from here after this long.
const LONGEST_LEAVE := 14.0

var body: ShoalBody
var at := Vector2.ZERO
var facing: float = 0.0
var state: State = State.STALK
var left: float = 0.0
## How long the state was set for.
var full: float = 1.0
## Quarters of her health lost; the first two each cost her a hand.
var tier: int = 0
## Where she means to land, and whether she has made up her mind.
var target := Vector2.ZERO
var locked: bool = false
## 0 to 1 on the way through the air.
var flown: float = 0.0
## 0 to 1: how near you are to being spat out.
var freed: float = 0.0

## Swallowed at the last feast.
var belly: int = 0
## Her health while she is out of the level.
var health_left: float = 0.0
## She has reached where she was going.
var arrived: bool = false

var _hunted: float = 0.0
var _scream_next: bool = false
var _way := Vector2.ZERO
var _route_wait: float = 0.0
var _drip: float = 0.0
var _from := Vector2.ZERO
var _near: bool = false
var _more: int = 0
var _feinted: bool = false
var _grips: int = 0
var _fired: float = 0.0
var _hurt_enough: bool = false
var _stride: float = STRIDE


func _init(own: ShoalBody, rest: float) -> void:
	body = own
	left = rest


func is_hunting() -> bool:
	return state == State.STALK or state == State.FEINT


## Crouched, and it is too late for her to change where she lands.
func locked_on() -> bool:
	return state == State.CROUCH and locked


## Hunting, rather than eating or on her way somewhere.
func is_after_you() -> bool:
	return state < State.COME


func is_eating() -> bool:
	return state == State.EAT


## At a feast, or on her way to one.
func is_feeding() -> bool:
	return state == State.COME or state == State.EAT


## Eating, or gagging on it because you broke in.
func was_eating() -> bool:
	return state == State.EAT or (state == State.OPEN and _scream_next)


## She is off to eat.
func come(shoal: Shoal) -> void:
	_enter(State.COME, INF)
	belly = 0
	shoal.say(&"her_comes", at)


## Her feast is broken up, or done. If you hurt her, she gags on it first.
func roused(shoal: Shoal, struck: bool) -> void:
	_hunted = 0.0
	if struck and (state == State.EAT or state == State.OPEN):
		_scream_next = true
		_enter(State.OPEN, shoal.def.open_seconds)
		shoal.say(&"her_fed", at)
		return
	scream(shoal)


## The swarm hears it and runs; you are hunted from here on.
func scream(shoal: Shoal) -> void:
	_scream_next = false
	_hunted = 0.0
	_enter(State.SHRIEK, 1.2)
	shoal.screamed = true
	shoal.say(&"her_scream", shoal.prey.at)
	shoal.jolt(0.0, 1.0)


func is_airborne() -> bool:
	return state == State.LEAP or state == State.HAS


func step(shoal: Shoal, delta: float) -> void:
	var swarm: SwarmSim = shoal.swarm
	at = swarm.positions[body.i]
	facing = swarm.facings[body.i]
	swarm.holding[body.i] = 1
	swarm.drives[body.i] = Vector2.ZERO
	if _hurt_enough:
		_shriek(shoal)
	left -= delta
	_hunted += delta if is_after_you() else 0.0
	match state:
		State.STALK:
			_stalk(shoal, delta)
		State.FEINT:
			_drive(shoal, 330.0 if left > FEINT * 0.5 else -180.0)
			if left <= 0.0:
				_enter(State.STALK, 0.25)
		State.CROUCH:
			_crouch(shoal, delta)
		State.LEAP:
			_leap(shoal)
		State.HAS:
			_chew(shoal, delta)
		State.OPEN:
			if left <= 0.0 and _scream_next:
				scream(shoal)
			elif left <= 0.0:
				_enter(State.STALK, shoal.def.rest_seconds * shoal.rng.randf_range(0.85, 1.15))
		State.SHRIEK:
			if left <= 0.0 and _scream_next:
				scream(shoal)
			elif left <= 0.0 and _hunted > TOO_SOON:
				leave(shoal)
			elif left <= 0.0:
				_enter(State.STALK, shoal.def.rest_seconds * 0.6)
		State.COME:
			_go(shoal, shoal.feast.seat(at), COME_PACE, delta)
			if at.distance_to(shoal.feast.den) < ShoalFeast.SEAT + THERE:
				_enter(State.EAT, INF)
		State.EAT:
			_sit(shoal, delta)
		State.LEAVE:
			_go(shoal, shoal.feast.den, LEAVE_PACE, delta)
			_bleed(shoal, delta)
			arrived = arrived or left <= 0.0 or at.distance_to(shoal.feast.den) < THERE * 3.0
	swarm.facings[body.i] = facing
	if (
		state in [State.STALK, State.OPEN, State.SHRIEK, State.EAT, State.COME]
		and not shoal.prey.dashing
	):
		var off: Vector2 = shoal.prey.at - at
		if off.length() < BULK:
			shoal.prey.push += off.normalized() * (BULK - off.length())


## What is left of a hit on her. She stops at each quarter of her health to shriek.
func soak(
	def: ShoalDef,
	health: float,
	most: float,
	amount: float,
	slash: bool,
	raw: bool,
) -> float:
	if is_airborne() or _hurt_enough:
		return 0.0
	var dealt: float = amount
	if not raw and (state == State.OPEN or state == State.EAT):
		dealt *= def.open_slash_scale if slash else def.open_scale
	elif not raw:
		dealt *= def.hide_scale
	var floor_at: float = most * (PARTS - 1 - tier) / PARTS
	if tier < PARTS - 1 and health - dealt <= floor_at:
		_hurt_enough = true
		return maxf(health - floor_at, 0.0)
	return dealt


## Something came down her throat as she opened up to pounce.
func choke(shoal: Shoal) -> void:
	_more = 0
	_enter(State.OPEN, shoal.def.open_seconds + 0.4)
	shoal.say(&"her_fed", at)
	shoal.jolt(0.1, 0.7)
	shoal.strike(body, shoal.def.feed_damage, Vector2.from_angle(facing + PI))


func _enter(next: State, seconds: float) -> void:
	state = next
	left = seconds
	full = maxf(seconds, 0.001)


## Off to the next feast, bleeding all the way there.
func leave(shoal: Shoal) -> void:
	_more = 0
	_scream_next = false
	arrived = false
	_route_wait = 0.0
	_enter(State.LEAVE, LONGEST_LEAVE)
	shoal.left_now = true
	shoal.say(&"her_leaves", at)


## Walks the level to `to`.
func _go(shoal: Shoal, to: Vector2, pace: float, delta: float) -> void:
	_route_wait -= delta
	if _route_wait <= 0.0:
		_route_wait = ROUTE_EVERY
		var den: Vector2 = shoal.feast.den
		_way = at.direction_to(to) if shoal.ground.open(at, to) else shoal.ground.route(at, den)
	var speed: float = shoal.swarm.def_of(body.i).move_speed * pace
	if at.distance_to(to) < 8.0:
		return
	_turn(_way.angle(), TURN_WALKING * delta)
	shoal.swarm.drives[body.i] = _way * speed
	_plough(shoal)
	_tread(shoal, speed * delta, at.distance_to(shoal.prey.at))


func _sit(shoal: Shoal, delta: float) -> void:
	_turn(at.angle_to_point(shoal.feast.den), TURN * delta)
	var seat: Vector2 = shoal.feast.seat(at)
	shoal.swarm.drives[body.i] = (seat - at).limit_length(60.0)


func _bleed(shoal: Shoal, delta: float) -> void:
	_drip -= shoal.swarm.drives[body.i].length() * delta
	if _drip <= 0.0:
		_drip = DRIP
		shoal.drips.append(at)


## She goes through crates, not round them.
func _plough(shoal: Shoal) -> void:
	shoal.smashed.append_array(shoal.ground.crates(at, SwarmSim.DRIVEN_WIDTH + 6.0))


## How a full belly slows her.
func _weight(shoal: Shoal) -> float:
	return 1.0 - minf(belly * shoal.def.belly_slow, shoal.def.belly_slow_most)


func _turn(to: float, most: float) -> void:
	facing += clampf(angle_difference(facing, to), -most, most)


func _drive(shoal: Shoal, speed: float) -> void:
	shoal.swarm.drives[body.i] = Vector2.from_angle(facing) * speed


func _stalk(shoal: Shoal, delta: float) -> void:
	var prey: Vector2 = shoal.prey.at
	var far: float = at.distance_to(prey)
	var speed: float = shoal.swarm.def_of(body.i).move_speed * _weight(shoal)
	if _hunted > shoal.def.hunt_seconds and not shoal.relentless:
		leave(shoal)
		return
	_plough(shoal)
	if shoal.ground.open(at, prey):
		_turn(at.angle_to_point(prey), TURN * delta)
		speed *= _pace(far)
		_drive(shoal, speed)
	else:
		var way: Vector2 = shoal.ground.way(at, prey)
		if way != Vector2.ZERO:
			_turn(way.angle(), TURN_WALKING * delta)
		shoal.swarm.drives[body.i] = way * speed
	_tread(shoal, speed * delta, far)
	if left <= 0.0 and far < shoal.def.pounce_reach and _is_set_up(shoal):
		_strike_or_feint(shoal, far)


static func _pace(far: float) -> float:
	for pace: Vector2 in PACES:
		if far > pace.x:
			return pace.y
	return CREEP


## You hear and feel each step, more the nearer she is.
func _tread(shoal: Shoal, gone: float, far: float) -> void:
	_stride -= gone
	if _stride > 0.0:
		return
	_stride = STRIDE
	shoal.say(&"her_step", at)
	shoal.jolt(0.0, clampf(0.3 - far / 1400.0, 0.0, 0.25))


## The ring is shut, or she is tired of waiting for it, and nothing is in the way.
func _is_set_up(shoal: Shoal) -> bool:
	var waited: bool = left < -shoal.def.wait_seconds
	if not waited and shoal.pack.bodies.size() >= FEWEST_TO_WAIT:
		if shoal.pack.closed() < FEWEST_TO_WAIT:
			return false
	return shoal.ground.lane(at, shoal.prey.at)


func _strike_or_feint(shoal: Shoal, far: float) -> void:
	if tier > 0 and not _feinted and shoal.rng.randf() < shoal.def.feint_chance:
		_feinted = true
		_enter(State.FEINT, FEINT)
		return
	_feinted = false
	_more = mini(tier, 2)
	_aim(shoal, shoal.def.crouch_seconds, far < NEAR)


func _aim(shoal: Shoal, seconds: float, near: bool) -> void:
	_enter(State.CROUCH, seconds)
	_near = near
	locked = false
	target = shoal.prey.at
	shoal.pack.ready_cup(shoal)
	shoal.say(&"her_crouch", at)


func _crouch(shoal: Shoal, delta: float) -> void:
	var fly: float = FLY_NEAR if _near else FLY_FAR
	var lock: float = minf(LOCK, full * 0.45)
	if left > lock:
		var lead: Vector2 = shoal.prey.velocity * shoal.def.lead * (lock + fly)
		target = shoal.ground.ahead(shoal.prey.at, lead)
		_turn(at.angle_to_point(shoal.prey.at), TURN_CROUCHED * delta)
	elif not locked:
		locked = true
		shoal.say(&"her_lock", at)
	if left <= 0.0:
		_from = at
		facing = at.angle_to_point(target)
		var far: float = minf(at.distance_to(target), shoal.def.pounce_reach)
		target = shoal.ground.flight(at, at + Vector2.from_angle(facing) * far)
		flown = 0.0
		_enter(State.LEAP, fly)
		shoal.say(&"her_leap", at)


func _leap(shoal: Shoal) -> void:
	flown = clampf(1.0 - left / full, 0.0, 1.0)
	at = _from.lerp(target, flown)
	shoal.swarm.positions[body.i] = at
	if left <= 0.0:
		_land(shoal)


func _land(shoal: Shoal) -> void:
	shoal.say(&"her_land", at)
	shoal.jolt(0.05, 0.6)
	shoal.smashed.append_array(shoal.ground.crates(at, CRUSH))
	var far: float = at.distance_to(shoal.prey.at)
	if far < shoal.def.catch_radius:
		_catch(shoal)
		return
	var ate: bool = shoal.pack.trampled(shoal, at)
	var close: bool = far < CLOSE_CALL and shoal.prey.spent
	if close:
		shoal.prey.dash_back = true
		shoal.say(&"her_dodged", shoal.prey.at)
	if _more > 0 and not ate:
		_more -= 1
		_aim(shoal, maxf(0.5, shoal.def.crouch_seconds * 0.66), far < NEAR)
	else:
		_enter(State.OPEN, shoal.def.open_seconds + (0.5 if close else 0.0))


func _catch(shoal: Shoal) -> void:
	_more = 0
	_fired = 0.0
	freed = 0.0
	_enter(State.HAS, shoal.def.hold_seconds)
	shoal.prey.gripped = true
	shoal.prey.hurt(shoal.def.grab_share * shoal.prey.max_health)
	shoal.say(&"her_grab", at)


func _chew(shoal: Shoal, delta: float) -> void:
	var need: float = shoal.def.free_seconds + shoal.def.grip_seconds * _grips
	need = minf(need, shoal.def.hold_seconds * 0.9)
	_fired += delta if shoal.prey.firing else 0.0
	freed = clampf(_fired / need, 0.0, 1.0)
	shoal.prey.mouth = at + Vector2.from_angle(facing) * MOUTH
	if freed >= 1.0:
		_spit(shoal)
	elif left <= 0.0:
		_bite(shoal)


func _spit(shoal: Shoal) -> void:
	_grips += 1
	shoal.prey.gripped = false
	var left_side: float = shoal.ground.reach(at, facing - PI * 0.5, 120.0)
	var right_side: float = shoal.ground.reach(at, facing + PI * 0.5, 120.0)
	var side: float = PI * (0.5 if right_side >= left_side else -0.5)
	shoal.prey.fling(Vector2.from_angle(facing + side) * SPIT)
	_enter(State.OPEN, minf(1.3, shoal.def.open_seconds))
	shoal.say(&"her_spit", at)
	shoal.jolt(0.08, 0.7)
	shoal.strike(body, shoal.def.free_damage, Vector2.from_angle(facing + PI))


func _bite(shoal: Shoal) -> void:
	_grips += 1
	shoal.prey.gripped = false
	shoal.prey.hurt(shoal.def.bite_share * shoal.prey.max_health, true)
	shoal.prey.fling(Vector2.from_angle(facing) * 520.0)
	shoal.say(&"her_bite", at)
	if shoal.relentless:
		_enter(State.STALK, shoal.def.rest_seconds)
	else:
		leave(shoal)
	shoal.jolt(0.1, 1.0)


func _shriek(shoal: Shoal) -> void:
	_hurt_enough = false
	tier += 1
	_more = 0
	_enter(State.SHRIEK, 0.9)
	shoal.say(&"her_shriek", at)
	shoal.jolt(0.1, 0.9)
	shoal.pack.let_go()
	if at.distance_to(shoal.prey.at) < SCREAM_REACH:
		shoal.prey.fling(at.direction_to(shoal.prey.at) * SCREAM)
