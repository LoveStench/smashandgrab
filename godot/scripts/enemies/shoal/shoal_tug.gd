class_name ShoalTug
extends RefCounted
## What a Tug does besides standing in your way: charges you towards Her, rushes
## in to hang on and drag you, and flies where you throw it.

const RUSH_SPEED := 290.0
const RUN_SPEED := 330.0
const FLY_SPEED := 720.0
const FLY_SECONDS := 0.6
const TAKE_HOLD := 34.0
const HOLD_AT := 26.0
const HOLD_SECONDS := 3.0
const HIT_DAMAGE := 45.0
const HIT_KNOCK := 520.0
const OWN_DAMAGE := 30.0
const DAZE := 1.6
const HER_REACH := 46.0


## Where it goes this tick while it is doing something.
static func act(shoal: Shoal, body: ShoalBody) -> Vector2:
	var at: Vector2 = shoal.swarm.positions[body.i]
	var prey: ShoalPrey = shoal.prey
	var to: Vector2 = at.direction_to(prey.at)
	match body.state:
		ShoalBody.State.GATHER:
			shoal.swarm.facings[body.i] = to.angle()
			if body.left <= 0.0:
				body.set_to(ShoalBody.State.RUSH, 0.8)
		ShoalBody.State.RUSH:
			return _rush(shoal, body, at, to)
		ShoalBody.State.LATCH:
			return _hang_on(shoal, body, at)
		ShoalBody.State.WIND:
			shoal.swarm.facings[body.i] = to.angle()
			if body.left <= 0.0:
				body.set_to(ShoalBody.State.RUN, 0.55)
				body.along = to.angle()
		ShoalBody.State.RUN:
			return _run(shoal, body, at)
		ShoalBody.State.FLY:
			return _fly(shoal, body, at)
	return Vector2.ZERO


## Hurls it from the player along `aim`, bent to Her if she is nearly in line.
static func hurl(shoal: Shoal, body: ShoalBody, aim: float) -> void:
	var from: Vector2 = shoal.prey.at
	var way: float = aim
	if shoal.her != null:
		var to_her: float = from.angle_to_point(shoal.her.at)
		way = to_her if absf(angle_difference(aim, to_her)) < 0.32 else aim
	body.set_to(ShoalBody.State.FLY, FLY_SECONDS)
	body.daze = 0.0
	body.along = way
	body.struck.clear()
	shoal.swarm.still(body.i)
	shoal.swarm.positions[body.i] = shoal.ground.slot(from, way, HOLD_AT)
	shoal.say(&"tug_throw", from)
	shoal.jolt(0.05, 0.3)


static func _rush(shoal: Shoal, body: ShoalBody, at: Vector2, to: Vector2) -> Vector2:
	var prey: ShoalPrey = shoal.prey
	shoal.swarm.facings[body.i] = to.angle()
	var over: bool = shoal.her.is_airborne() or shoal.her.state == ShoalHer.State.OPEN
	if body.left <= 0.0 or over:
		body.set_to(ShoalBody.State.FREE, 1.0)
	elif at.distance_to(prey.at) < TAKE_HOLD and not prey.dashing:
		body.set_to(ShoalBody.State.LATCH, HOLD_SECONDS)
		shoal.say(&"tug_grab", at)
		shoal.jolt(0.0, 0.3)
	return to * RUSH_SPEED


static func _hang_on(shoal: Shoal, body: ShoalBody, at: Vector2) -> Vector2:
	var her: ShoalHer = shoal.her
	if body.left <= 0.0 or not (her.is_hunting() or her.state == ShoalHer.State.CROUCH):
		body.set_to(ShoalBody.State.FREE, 1.2)
		return Vector2.ZERO
	shoal.swarm.facings[body.i] = shoal.prey.at.angle_to_point(her.at)
	var hanging: Array[ShoalBody] = shoal.pack.hanging()
	var place: float = ShoalBody.fan(hanging.find(body), hanging.size(), 0.95)
	var behind: float = her.at.angle_to_point(shoal.prey.at) + place
	return (shoal.prey.at + Vector2.from_angle(behind) * HOLD_AT - at) * 14.0


## A charge that knocks you towards Her, or off Her while she is open.
static func _run(shoal: Shoal, body: ShoalBody, at: Vector2) -> Vector2:
	var prey: ShoalPrey = shoal.prey
	var her: ShoalHer = shoal.her
	shoal.swarm.facings[body.i] = body.along
	var open: bool = her.state == ShoalHer.State.OPEN
	if body.left <= 0.0 or not (her.is_hunting() or open):
		body.set_to(ShoalBody.State.FREE, shoal.rng.randf_range(0.6, 1.2))
	elif at.distance_to(prey.at) < shoal.swarm.radius_of(body.i) + 13.0 and not prey.dashing:
		body.set_to(ShoalBody.State.FREE, shoal.rng.randf_range(0.7, 1.2))
		shoal.swarm.knock(body.i, Vector2.from_angle(body.along) * -160.0)
		prey.fling(prey.at.direction_to(her.at) * (-430.0 if open else 290.0))
		prey.hurt(1.0)
		shoal.say(&"tug_shove", at)
		shoal.jolt(0.0, 0.2)
	return Vector2.from_angle(body.along) * RUN_SPEED


static func _fly(shoal: Shoal, body: ShoalBody, at: Vector2) -> Vector2:
	shoal.swarm.facings[body.i] += 0.27
	for other: ShoalBody in shoal.pack.bodies:
		if other == body or body.struck.has(other.id) or other.state == ShoalBody.State.FLY:
			continue
		var gap: float = at.distance_to(shoal.swarm.positions[other.i])
		if gap < shoal.swarm.radius_of(body.i) + shoal.swarm.radius_of(other.i) + 6.0:
			_bowl_over(shoal, body, other, at)
	var way := Vector2.from_angle(body.along)
	var her: ShoalHer = shoal.her
	if her != null and not her.is_airborne() and at.distance_to(her.at) < HER_REACH:
		_meet_her(shoal, body, way)
		return Vector2.ZERO
	if body.left <= 0.0 or shoal.ground.is_wall(at + way * 18.0):
		_drop(shoal, body)
		return Vector2.ZERO
	return way * FLY_SPEED


static func _bowl_over(shoal: Shoal, body: ShoalBody, other: ShoalBody, at: Vector2) -> void:
	var way: Vector2 = at.direction_to(shoal.swarm.positions[other.i])
	body.struck.append(other.id)
	other.stun(DAZE, 1.0)
	shoal.swarm.knock(other.i, way * HIT_KNOCK)
	shoal.strike(other, HIT_DAMAGE, way)
	shoal.say(&"tug_shove", at)
	shoal.jolt(0.02, 0.2)


## Down her throat if she is opening up to pounce; off her hide if not.
static func _meet_her(shoal: Shoal, body: ShoalBody, way: Vector2) -> void:
	var her: ShoalHer = shoal.her
	var gaping: bool = her.state == ShoalHer.State.CROUCH and her.left < her.full * 0.7
	if gaping or her.was_eating():
		shoal.strike(body, INF, way)
		her.choke(shoal)
		return
	_drop(shoal, body)
	shoal.swarm.knock(body.i, way * -300.0)
	shoal.strike(her.body, shoal.def.throw_damage, way)
	shoal.say(&"tug_shove", her.at)
	shoal.jolt(0.04, 0.3)


static func _drop(shoal: Shoal, body: ShoalBody) -> void:
	body.set_to(ShoalBody.State.FREE, 1.0)
	body.daze = DAZE
	shoal.strike(body, OWN_DAMAGE, Vector2.from_angle(body.along))
