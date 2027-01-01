class_name ShoalPack
extends RefCounted
## Her pack. They hold you where She can reach: Tugs keep between you and the way
## out and knock you towards her, Netters spread across the gaps, a Gaffer hooks
## you, Lanterns hang back and glare. As she crouches, Tugs and Netters ring the
## spot she aims at and leave one way out. In a tight room, where there is
## nowhere to circle, Netters stand in the ways out instead.

## Who comes, in this order, over and over.
const PLAN: Array[String] = [
	"tug",
	"netter",
	"tug",
	"gaffer",
	"tug",
	"netter",
	"lantern",
	"tug",
	"netter",
	"tug",
	"netter",
	"gaffer",
]
const KINDS: Array[String] = ["tug", "gaffer", "netter", "lantern"]
const CUP_SPEED := 440.0
const CUP_REACH := 66.0
## Further off than this, or out of sight, they hurry.
const FAR := 380.0
const HURRY := 250.0
const SQUEEZE_BEFORE := 2.2
const SQUEEZE_FROM := 420.0
const RUSHERS := 3
const SLASH_REACH := 50.0
const LINE_REACH := 185.0
const HOOK_SECONDS := 2.4
## A room with fewer ways this long than this is tight.
const WIDE_WAYS := 4
const WIDE := 150.0
const LOOK_EVERY := 0.25
const TUG_BODY := 26.0
const NET_BODY := 27.0
const FLASH_REACH := 150.0
const FLASH_DAZE := 2.5
const TRAMPLE := 46.0
const TRAMPLE_SHOVE := 60.0
const LANE := 62.0

var bodies: Array[ShoalBody] = []
## The Gaffer holding the player, and the one about to try.
var hook: ShoalBody
var helper: ShoalBody
## The way out the cup leaves.
var gap: float = 0.0
var tight: bool = false

var _exits := PackedFloat32Array()
var _look_wait: float = 0.0
## The way from the player to Her, now and eased.
var _to_her: float = 0.0
var _side: float = 0.0
var _bump_wait: float = 2.0
var _squeezing: bool = false
var _turn: int = 0
var _clock: float = 0.0
var _crowded: bool = false


func step(shoal: Shoal, delta: float) -> void:
	_clock += delta
	_bump_wait -= delta
	_count_off()
	for body: ShoalBody in bodies:
		body.tick(delta)
	var hunting: bool = shoal.her != null and shoal.her.is_after_you()
	if hunting:
		_look(shoal, delta)
		_squeeze(shoal)
	for body: ShoalBody in bodies:
		shoal.swarm.holding[body.i] = (
			1 if body.state in [ShoalBody.State.LATCH, ShoalBody.State.FLY] else 0
		)
		shoal.swarm.drives[body.i] = _move(shoal, body, delta)
	if hunting and not shoal.prey.gripped:
		_hold_back(shoal)
		_drag(shoal, delta)


## The kind missing most from a pack of `size`, or "" if it is full.
func wanted(size: int) -> String:
	if bodies.size() >= size:
		return ""
	var left: Dictionary[String, int] = { }
	for body: ShoalBody in bodies:
		left[body.kind] = left.get(body.kind, 0) + 1
	for k: int in size:
		var kind: String = PLAN[k % PLAN.size()]
		left[kind] = left.get(kind, 0) - 1
		if left[kind] < 0:
			return kind
	return "netter"


func of_kind(kind: String) -> Array[ShoalBody]:
	return bodies.filter(
		func(body: ShoalBody) -> bool:
			return body.kind == kind,
	)


func hanging() -> Array[ShoalBody]:
	return bodies.filter(
		func(body: ShoalBody) -> bool:
			return body.state == ShoalBody.State.LATCH,
	)


## How many Tugs and Netters are round the player, on their feet.
func closed() -> int:
	var n: int = 0
	for body: ShoalBody in bodies:
		if _blocks(body) and body.is_up() and body.at_distance < 150.0:
			n += 1
	return n


## She is crouching: shake it off, and pick the way out to leave.
func ready_cup(shoal: Shoal) -> void:
	for body: ShoalBody in bodies:
		if body.daze > 0.0 and not body.blind and body.state != ShoalBody.State.FLY:
			body.daze = minf(body.daze, 0.1)
	var prey: ShoalPrey = shoal.prey
	var want: float = _to_her + PI * 0.5
	if prey.velocity.length() > 30.0:
		want = (-prey.velocity).angle()
	gap = want
	var best: float = INF
	for way: float in shoal.ground.exits(prey.at, 120.0):
		var off: float = absf(angle_difference(want, way))
		if off < best:
			best = off
			gap = way
	_crowded = shoal.ground.exits(prey.at, 115.0).size() < ShoalGround.WAYS


## Everyone here now goes, and does not come back.
func leave() -> void:
	let_go()
	for body: ShoalBody in bodies:
		body.leaving = true
		if body.state != ShoalBody.State.FLY:
			body.set_to(ShoalBody.State.FREE, 0.0)


func let_go() -> void:
	hook = null
	for body: ShoalBody in hanging():
		body.set_to(ShoalBody.State.FREE, 1.2)


## The player slashed: everyone in reach lets go, and the nearest Tug is thrown.
func slashed(shoal: Shoal, aim: Vector2, half_arc: float) -> void:
	var held: ShoalBody = hook
	if held != null:
		_yank(shoal, held)
	var thrown: ShoalBody = _nearest_tug(shoal) if shoal.scatter <= 0.0 else null
	var crouched: bool = shoal.her != null and shoal.her.state == ShoalHer.State.CROUCH
	for body: ShoalBody in bodies:
		if body == thrown or body == held or not _in_reach(shoal, body):
			continue
		var to: Vector2 = shoal.swarm.positions[body.i] - shoal.prey.at
		if absf(aim.angle_to(to)) <= half_arc:
			body.stun(0.4 if crouched else 0.9, 1.0)
	if thrown != null:
		shoal.feast.thrown_at(shoal)
		ShoalTug.hurl(shoal, thrown, aim.angle())


## A dash breaks every hold.
func dashed(shoal: Shoal) -> void:
	if hook != null:
		_yank(shoal, hook)
	for body: ShoalBody in hanging():
		body.stun(0.9, 1.5)
		shoal.say(&"tug_shove", shoal.prey.at)


## A Lantern went off at `at`: everyone near is blinded.
func dazzled(shoal: Shoal, at: Vector2) -> void:
	for body: ShoalBody in bodies:
		if shoal.swarm.positions[body.i].distance_to(at) < FLASH_REACH:
			body.stun(FLASH_DAZE, 1.0)
			body.blind = true
			if hook == body:
				hook = null
	shoal.say(&"lantern_burst", at)
	shoal.jolt(0.0, 0.3)


## She landed at `at`. Anyone dazed there is eaten (true); the rest are thrown clear.
func trampled(shoal: Shoal, at: Vector2) -> bool:
	var eaten: ShoalBody
	for body: ShoalBody in bodies:
		var off: Vector2 = shoal.swarm.positions[body.i] - at
		if eaten == null and body.daze > 0.0 and off.length() < TRAMPLE:
			eaten = body
		elif off.length() < TRAMPLE_SHOVE:
			shoal.swarm.knock(body.i, off.normalized() * 420.0)
	if eaten == null:
		return false
	shoal.strike(eaten, INF, Vector2.ZERO)
	shoal.say(&"her_fed", at)
	return true


func _count_off() -> void:
	var seen: Dictionary[String, int] = { }
	var cups: int = 0
	for k: int in bodies.size():
		var body: ShoalBody = bodies[k]
		body.place = k
		body.places = bodies.size()
		body.rank = seen.get(body.kind, 0)
		seen[body.kind] = body.rank + 1
		body.cup = cups if _blocks(body) and body.is_up() else -1
		cups += 1 if body.cup >= 0 else 0
	for body: ShoalBody in bodies:
		body.ranks = seen[body.kind]
		body.cups = cups


static func _blocks(body: ShoalBody) -> bool:
	return not body.leaving and (body.kind == "tug" or body.kind == "netter")


func _look(shoal: Shoal, delta: float) -> void:
	_to_her = shoal.prey.at.angle_to_point(shoal.her.at)
	_side += angle_difference(_side, _to_her) * minf(1.0, delta * 1.6)
	for body: ShoalBody in bodies:
		body.at_distance = shoal.swarm.positions[body.i].distance_to(shoal.prey.at)
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = LOOK_EVERY
		_exits = shoal.ground.exits(shoal.prey.at, WIDE)
		tight = _exits.size() < WIDE_WAYS


## Before a pounce they close in: Tugs rush to hang on, or a Gaffer tries its
## line, in turn; once she is hurt, both.
func _squeeze(shoal: Shoal) -> void:
	var her: ShoalHer = shoal.her
	var near: bool = her.at.distance_to(shoal.prey.at) < SQUEEZE_FROM
	var soon: bool = her.state == ShoalHer.State.STALK and her.left < SQUEEZE_BEFORE and near
	var squeezing: bool = soon or her.state == ShoalHer.State.CROUCH
	if squeezing and not _squeezing:
		_turn += 1
		var both: bool = her.tier > 0
		helper = _nearest("gaffer") if both or _turn % 2 == 0 else null
		if helper != null:
			helper.left = 0.3
		if both or helper == null:
			_send_tugs()
	elif not squeezing:
		helper = null
	_squeezing = squeezing


func _nearest(kind: String) -> ShoalBody:
	var best: ShoalBody
	for body: ShoalBody in of_kind(kind):
		if body.is_up() and (best == null or body.at_distance < best.at_distance):
			best = body
	return best


func _send_tugs() -> void:
	var tugs: Array[ShoalBody] = of_kind("tug").filter(
		func(body: ShoalBody) -> bool:
			return body.is_up(),
	)
	tugs.sort_custom(
		func(a: ShoalBody, b: ShoalBody) -> bool:
			return a.at_distance < b.at_distance,
	)
	for body: ShoalBody in tugs.slice(0, RUSHERS):
		body.set_to(ShoalBody.State.GATHER, 0.4)


func _move(shoal: Shoal, body: ShoalBody, delta: float) -> Vector2:
	if body.state == ShoalBody.State.FLY:
		return ShoalTug.act(shoal, body)
	if shoal.her == null or body.leaving or not shoal.her.is_after_you():
		return _flee(shoal, body, delta)
	if body.daze > 0.0:
		return Vector2.ZERO
	match body.state:
		ShoalBody.State.FREE:
			return _roam(shoal, body, delta)
		ShoalBody.State.AIM, ShoalBody.State.HOOK:
			return _fish(shoal, body)
	return ShoalTug.act(shoal, body)


func _flee(shoal: Shoal, body: ShoalBody, delta: float) -> Vector2:
	body.state = ShoalBody.State.FREE
	body.spread = 0.2
	var way: Vector2 = shoal.ground.away(shoal.swarm.positions[body.i], shoal.prey.at)
	if way == Vector2.ZERO:
		return way
	way = way.rotated(sin(_clock * 5.0 + body.phase) * 0.7)
	_face(shoal, body, way.angle(), 8.0 * delta)
	return way * (75.0 if shoal.scatter > 0.0 else 160.0)


## A Gaffer throws its line, and while it holds, you are slow and She is not.
func _fish(shoal: Shoal, body: ShoalBody) -> Vector2:
	var at: Vector2 = shoal.swarm.positions[body.i]
	var prey: ShoalPrey = shoal.prey
	shoal.swarm.facings[body.i] = at.angle_to_point(prey.at)
	if body.state == ShoalBody.State.HOOK:
		if body.left <= 0.0 or hook != body or prey.gripped:
			hook = null if hook == body else hook
			body.set_to(ShoalBody.State.FREE, 4.0)
		return Vector2.ZERO
	if body.left > 0.0:
		return Vector2.ZERO
	helper = null
	var caught: bool = body.at_distance < LINE_REACH and shoal.ground.open(at, prey.at)
	if not caught or hook != null or prey.gripped or prey.dashing:
		body.set_to(ShoalBody.State.FREE, 2.0)
		return Vector2.ZERO
	body.set_to(ShoalBody.State.HOOK, HOOK_SECONDS)
	hook = body
	prey.hurt(2.0)
	shoal.say(&"gaffer_hook", prey.at)
	shoal.jolt(0.0, 0.25)
	return Vector2.ZERO


## Goes to its place, or hurries after you if it has been left behind.
func _roam(shoal: Shoal, body: ShoalBody, delta: float) -> Vector2:
	var at: Vector2 = shoal.swarm.positions[body.i]
	var prey: Vector2 = shoal.prey.at
	var facing_prey: float = at.angle_to_point(prey)
	_face(shoal, body, facing_prey, (3.2 if body.kind == "tug" else 7.0) * delta)
	if shoal.prey.gripped:
		return prey.direction_to(at) * 60.0
	if body.at_distance > FAR or not shoal.ground.open(at, prey):
		var way: Vector2 = shoal.ground.way(at, prey)
		_face(shoal, body, way.angle(), 9.0 * delta)
		return way * HURRY
	var goal: Vector2 = _goal(shoal, body)
	if body.state != ShoalBody.State.FREE:
		return Vector2.ZERO
	var crouched: bool = shoal.her.state == ShoalHer.State.CROUCH
	var speed: float = minf(body.speed, at.distance_to(goal) * (13.0 if crouched else 4.0))
	var along: Vector2 = at.direction_to(goal) * speed
	if not _blocks(body) and (crouched or shoal.her.state == ShoalHer.State.LEAP):
		along += _clear_lane(shoal, at)
	return along


func _face(shoal: Shoal, body: ShoalBody, to: float, most: float) -> void:
	var now: float = shoal.swarm.facings[body.i]
	shoal.swarm.facings[body.i] = now + clampf(angle_difference(now, to), -most, most)


## Where this one should be standing now; sets how fast it goes there.
func _goal(shoal: Shoal, body: ShoalBody) -> Vector2:
	body.speed = shoal.swarm.def_of(body.i).move_speed
	body.spread = 0.3
	if shoal.her.state == ShoalHer.State.CROUCH and body.cup >= 0:
		body.speed = CUP_SPEED
		body.spread = 1.0
		var wide: float = minf(0.8, (4.6 if _crowded else 3.9) / maxi(body.cups, 1))
		var angle: float = gap + PI + ShoalBody.fan(body.cup, body.cups, wide)
		return shoal.ground.slot(shoal.her.target, angle, CUP_REACH)
	if body.kind == "tug":
		return _tug_goal(shoal, body)
	if body.kind == "netter" and (_squeezing or tight):
		return _net_goal(shoal, body)
	return _ring_goal(shoal, body)


func _tug_goal(shoal: Shoal, body: ShoalBody) -> Vector2:
	var her: ShoalHer = shoal.her
	var prey: Vector2 = shoal.prey.at
	var out: float = _to_her + PI
	var open: bool = her.state == ShoalHer.State.OPEN
	var her_far: float = her.at.distance_to(prey)
	var may_charge: bool = body.left <= 0.0 and _bump_wait <= 0.0
	if open:
		body.speed = 230.0
		if may_charge and body.at_distance < 120.0 and her_far < 230.0:
			_charge(shoal, body, 0.35, 1.3)
	var press: bool = her.is_hunting() and hook == null and hanging().is_empty()
	var behind: float = prey.angle_to_point(shoal.swarm.positions[body.i])
	if press and may_charge and her_far > 140.0 and body.at_distance < 105.0:
		if absf(angle_difference(behind, out)) < 1.5:
			_charge(shoal, body, 0.25, 1.0)
	var place: float = ShoalBody.fan(body.rank, body.ranks, minf(0.6, 2.2 / body.ranks))
	return shoal.ground.slot(prey, out + place, 64.0 if press else 120.0)


func _charge(shoal: Shoal, body: ShoalBody, tell: float, wait: float) -> void:
	body.set_to(ShoalBody.State.WIND, tell)
	_bump_wait = shoal.def.bump_seconds * wait


## Netters stand in the ways out of a tight room, and across your back in a wide one.
func _net_goal(shoal: Shoal, body: ShoalBody) -> Vector2:
	var prey: Vector2 = shoal.prey.at
	body.speed = 250.0
	var place: float = ShoalBody.fan(body.rank, body.ranks, minf(0.5, 2.4 / body.ranks))
	var angle: float = _side + PI + place * 1.9
	var far: float = 120.0
	if tight and not _exits.is_empty():
		angle = _exits[body.rank % _exits.size()]
		far = 90.0 + 30.0 * (body.rank / _exits.size())
	var goal: Vector2 = shoal.ground.slot(prey, angle, far)
	var gone: float = goal.distance_to(shoal.swarm.positions[body.i])
	body.spread = clampf(1.4 - gone / 90.0, 0.15, 1.0)
	return goal


func _ring_goal(shoal: Shoal, body: ShoalBody) -> Vector2:
	var prey: Vector2 = shoal.prey.at
	if body == helper:
		body.speed *= 1.27
		if body.left <= 0.0 and shoal.her.is_hunting() and body.at_distance < 175.0:
			body.set_to(ShoalBody.State.AIM, 0.45)
		return shoal.ground.slot(prey, _side + PI + 1.25, 135.0)
	var place: float = ShoalBody.fan(body.place, body.places, 4.4 / body.places)
	var angle: float = _side + PI + place + sin(_clock * 0.6) * 0.12
	return shoal.ground.slot(prey, angle, 310.0)


## The others part to make Her a lane.
func _clear_lane(shoal: Shoal, at: Vector2) -> Vector2:
	var along: Vector2 = shoal.her.at.direction_to(shoal.prey.at)
	var off: Vector2 = at - shoal.her.at
	var down: float = off.dot(along)
	var aside: float = off.dot(along.orthogonal())
	var far: float = shoal.her.at.distance_to(shoal.prey.at)
	if down < -20.0 or down > far + 10.0 or absf(aside) > LANE:
		return Vector2.ZERO
	return along.orthogonal() * (230.0 if aside >= 0.0 else -230.0)


## Tugs and spread Netters do not let you through, and as she takes off they
## shove you back under her.
func _hold_back(shoal: Shoal) -> void:
	var prey: ShoalPrey = shoal.prey
	for body: ShoalBody in bodies:
		var wide: float = _body_width(body)
		if wide <= 0.0 or body.leaving or not body.is_up():
			continue
		var at: Vector2 = shoal.swarm.positions[body.i]
		var off: Vector2 = prey.at - at
		if off.length() >= wide:
			continue
		if prey.dashing and not prey.dash_stopped:
			if off.dot(prey.dash_way) >= 0.0:
				continue
			prey.dash_stopped = true
			body.ping = 0.12
			shoal.say(&"tug_shove", at)
			shoal.jolt(0.0, 0.25)
		if shoal.her.state == ShoalHer.State.LEAP or shoal.her.locked_on():
			_shove_under(shoal, body)
		else:
			prey.push += off.normalized() * (wide - off.length())


static func _body_width(body: ShoalBody) -> float:
	if body.kind == "netter":
		return NET_BODY if body.spread > 0.6 else 0.0
	if body.kind != "tug":
		return 0.0
	var busy: bool = body.state in [ShoalBody.State.RUN, ShoalBody.State.LATCH]
	return 0.0 if busy else TUG_BODY


func _shove_under(shoal: Shoal, body: ShoalBody) -> void:
	var off: Vector2 = shoal.her.target - shoal.prey.at
	if off.length() < 14.0 or off.length() > 110.0 or body.shove_wait > 0.0:
		return
	body.shove_wait = 0.25
	body.ping = 0.12
	shoal.prey.fling(off.normalized() * shoal.def.shove_speed)
	shoal.say(&"tug_shove", shoal.prey.at)
	shoal.jolt(0.0, 0.25)


## Whatever has hold of you slows you and drags you to Her.
func _drag(shoal: Shoal, delta: float) -> void:
	var prey: ShoalPrey = shoal.prey
	var way: Vector2 = prey.at.direction_to(shoal.her.at)
	var on: int = hanging().size()
	prey.drag = 1.0 - 0.17 * on
	if hook != null:
		prey.drag = 0.63
		prey.push += way * shoal.def.hook_speed * delta
	if on > 0 and not prey.dashing and prey.at.distance_to(shoal.her.at) > 70.0:
		prey.push += way * shoal.def.drag_speed * on * delta


## Breaking the line whips the Gaffer off its feet, towards you.
func _yank(shoal: Shoal, body: ShoalBody) -> void:
	hook = null
	body.stun(1.8, 4.0)
	shoal.swarm.knock(body.i, shoal.swarm.positions[body.i].direction_to(shoal.prey.at) * 620.0)
	shoal.say(&"gaffer_snap", shoal.prey.at)
	shoal.jolt(0.0, 0.25)


func _in_reach(shoal: Shoal, body: ShoalBody) -> bool:
	var far: float = shoal.swarm.positions[body.i].distance_to(shoal.prey.at)
	return far < SLASH_REACH + shoal.swarm.radius_of(body.i)


func _nearest_tug(shoal: Shoal) -> ShoalBody:
	var best: ShoalBody
	var best_far: float = INF
	for body: ShoalBody in of_kind("tug"):
		var far: float = shoal.swarm.positions[body.i].distance_to(shoal.prey.at)
		var alive: bool = shoal.swarm.health[body.i] > 0.0
		if alive and body.state != ShoalBody.State.FLY and _in_reach(shoal, body) and far < best_far:
			best = body
			best_far = far
	return best
