class_name ShoalFeast
extends RefCounted
## A feast: a big room where the gang herd live swarm for Her. It waits until the
## player is near, so they always see it. Lanterns lure the swarm in, Netters pen
## it, Tugs drag it to her mouth, and a Gaffer keeps watch. Hurt any of them or
## come too close and it breaks up: the swarm bolts, the gang leave, and she turns
## on you. Left alone, she finishes, heavy and slow, and then hunts you.

enum Phase {
	NONE,
	SET, ## Laid out in a room, waiting for the player.
	HERD,
	QUIET, ## All eaten. She listens.
}

const GANG: Array[String] = ["lantern", "lantern", "netter", "netter", "tug", "tug", "gaffer"]
const LURE_SECONDS := 4.0
const PEN := 78.0
const CIRCLE := 0.55
const SEAT := 92.0
const MOUTH := 36.0
const SWALLOW := 24.0
const TAKE := 24.0
const TUG_SPEED := 250.0
const RUNNER_SPEED := 110.0
## They notice the player this close to one of the gang, or to Her.
const NOTICE := 105.0
## It takes them this long to look up: time to dash in and throw a Tug.
const SLOW_TO_NOTICE := 0.6
const MURMUR := 2.6

var phase: Phase = Phase.NONE
var den := Vector2.ZERO
## The first of the raid, which may begin at once.
var is_first: bool = true
var seconds: float = 0.0
## Stable ids of the swarm being herded, and where each is this tick.
var herd := PackedInt32Array()
## The player broke it up, and whether by hurting Her.
var disturbed: bool = false
var struck_her: bool = false
## Set for one tick as the herding begins: the raid gives it the swarm at hand.
var began: bool = false

var _index: Dictionary[int, int] = { }
var _carried: Dictionary[int, int] = { }
var _bite_wait: float = 0.0
var _murmur_wait: float = 0.0
var _seen: float = 0.0


func is_on() -> bool:
	return phase != Phase.NONE


## Under way: nothing else comes while it lasts.
func is_running() -> bool:
	return phase == Phase.HERD or phase == Phase.QUIET


func lay(at: Vector2) -> void:
	_enter(Phase.SET)
	is_first = den == Vector2.ZERO
	den = at
	herd.clear()
	_index.clear()
	_carried.clear()
	disturbed = false
	struck_her = false
	_seen = 0.0


## Enemy i is part of the herd from now on.
func take(swarm: SwarmSim, i: int) -> void:
	herd.append(swarm.ids[i])
	swarm.lead(i)


func has(id: int) -> bool:
	return is_on() and herd.has(id)


## The player hurled one of the Tugs: if she is at her meal, it may be at her.
func thrown_at(shoal: Shoal) -> void:
	disturbed = is_on()
	struck_her = struck_her or (shoal.her != null and shoal.her.is_feeding())


## Where she sits to eat, on the side she came from.
func seat(from: Vector2) -> Vector2:
	return den + den.direction_to(from) * SEAT


func step(shoal: Shoal, delta: float) -> void:
	began = false
	seconds += delta
	_find(shoal.swarm)
	_murmur(shoal, delta)
	match phase:
		Phase.SET:
			_wait(shoal)
		Phase.HERD:
			_herd(shoal, delta)
		Phase.QUIET:
			_still(shoal)
			if seconds > shoal.def.quiet_seconds:
				break_up(shoal)
				return
	_seen = _seen + delta if _is_noticed(shoal) else 0.0
	if disturbed or _seen > SLOW_TO_NOTICE:
		break_up(shoal)


## Everyone bolts. She screams, here or from wherever she is; so soon after a hunt
## she does not, and they lay another somewhere else.
func break_up(shoal: Shoal) -> void:
	var too_soon: bool = (
		phase == Phase.SET and not is_first and seconds < shoal.def.breather_seconds
	)
	finish(shoal)
	if too_soon:
		shoal.left_now = true
	elif shoal.her == null:
		shoal.wants_her = true
	else:
		shoal.her.roused(shoal, struck_her)


## It is over: the swarm runs and the gang leave.
func finish(shoal: Shoal) -> void:
	_enter(Phase.NONE)
	_find(shoal.swarm)
	for id: int in herd:
		if _index.has(id):
			shoal.swarm.let_go(_index[id])
			shoal.swarm.fleeing[_index[id]] = 1
	herd.clear()
	_carried.clear()
	shoal.pack.leave()


func _enter(next: Phase) -> void:
	phase = next
	seconds = 0.0


func _find(swarm: SwarmSim) -> void:
	_index.clear()
	for i: int in swarm.count:
		if swarm.is_led(i):
			_index[swarm.ids[i]] = i
	for k: int in range(herd.size() - 1, -1, -1):
		if not _index.has(herd[k]):
			herd.remove_at(k)


## A low wet song that carries into the next room.
func _murmur(shoal: Shoal, delta: float) -> void:
	_murmur_wait -= delta
	if _murmur_wait <= 0.0 and phase != Phase.QUIET:
		_murmur_wait = MURMUR
		shoal.say(&"shoal_feast", den)


func _wait(shoal: Shoal) -> void:
	_still(shoal)
	if shoal.relentless:
		return
	var rested: bool = is_first or seconds > shoal.def.breather_seconds
	if not rested and not shoal.ground.open(shoal.prey.at, den):
		return
	if shoal.ground.walk(den) < shoal.def.feast_reach:
		began = true
		_enter(Phase.HERD)
		for id: int in herd:
			if _index.has(id):
				shoal.swarm.awake[_index[id]] = 1


func _still(shoal: Shoal) -> void:
	for body: ShoalBody in shoal.pack.bodies:
		if not body.leaving:
			shoal.swarm.drives[body.i] = Vector2.ZERO
	for id: int in herd:
		if _index.has(id):
			shoal.swarm.drives[_index[id]] = Vector2.ZERO


func _is_noticed(shoal: Shoal) -> bool:
	var prey: Vector2 = shoal.prey.at
	if shoal.her != null and shoal.her.is_feeding() and shoal.her.at.distance_to(prey) < NOTICE:
		return true
	for body: ShoalBody in shoal.pack.bodies:
		var at: Vector2 = shoal.swarm.positions[body.i]
		if not body.leaving and at.distance_to(prey) < NOTICE and shoal.ground.open(at, prey):
			return true
	return false


func _herd(shoal: Shoal, delta: float) -> void:
	for body: ShoalBody in shoal.pack.bodies:
		if not body.leaving and body.is_up():
			_work(shoal, body)
	for k: int in herd.size():
		if not _carried.values().has(herd[k]):
			_run(shoal, _index[herd[k]], k)
	_feed(shoal, delta)
	if herd.is_empty():
		_enter(Phase.QUIET)
		shoal.pack.leave()


func _work(shoal: Shoal, body: ShoalBody) -> void:
	var at: Vector2 = shoal.swarm.positions[body.i]
	var turn: float = TAU * body.rank / body.ranks
	var goal: Vector2 = den
	var speed: float = shoal.swarm.def_of(body.i).move_speed
	var look: float = at.angle_to_point(den)
	match body.kind:
		"lantern":
			var far: float = PEN * 2.2 * clampf(1.0 - seconds / LURE_SECONDS, 0.12, 1.0)
			goal = shoal.ground.slot(den, turn + seconds * 0.3, far)
			speed *= 0.7
		"netter":
			body.spread = 1.0
			goal = shoal.ground.slot(den, turn + PI * 0.5 + seconds * CIRCLE, PEN + 20.0)
		"gaffer":
			look = at.angle_to_point(shoal.prey.at)
			goal = shoal.ground.slot(den, den.angle_to_point(shoal.prey.at), PEN + 62.0)
		"tug":
			if _drag(shoal, body, at):
				return
			goal = shoal.ground.slot(den, turn + PI * 0.25 - seconds * CIRCLE, PEN + 48.0)
	_go(shoal, body.i, goal, speed, look)


func _go(shoal: Shoal, i: int, goal: Vector2, speed: float, look: float) -> void:
	var at: Vector2 = shoal.swarm.positions[i]
	var pace: float = minf(speed, at.distance_to(goal) * 4.0)
	shoal.swarm.drives[i] = at.direction_to(goal) * pace
	var now: float = shoal.swarm.facings[i]
	shoal.swarm.facings[i] = lerp_angle(now, look, 0.12)


## A Tug fetches one and hauls it to Her. False while she is not eating.
func _drag(shoal: Shoal, body: ShoalBody, at: Vector2) -> bool:
	if shoal.her == null or not shoal.her.is_eating() or herd.is_empty():
		_carried.erase(body.id)
		return false
	if not _index.has(_carried.get(body.id, -1)):
		_carried[body.id] = _nearest(shoal.swarm, at)
		body.state = ShoalBody.State.FREE
	if not _index.has(_carried[body.id]):
		return false
	var runner: int = _index[_carried[body.id]]
	var there: Vector2 = shoal.swarm.positions[runner]
	if body.state == ShoalBody.State.FREE:
		_go(shoal, body.i, there, TUG_SPEED, at.angle_to_point(there))
		shoal.swarm.drives[runner] = Vector2.ZERO
		if at.distance_to(there) < TAKE + 4.0:
			body.state = ShoalBody.State.LATCH
		return true
	var mouth: Vector2 = shoal.her.at + Vector2.from_angle(shoal.her.facing) * MOUTH
	var way: Vector2 = at.direction_to(mouth)
	shoal.swarm.drives[body.i] = way * TUG_SPEED * 0.6
	shoal.swarm.facings[body.i] = way.angle()
	shoal.swarm.drives[runner] = (at + way * TAKE - there) * 12.0
	if there.distance_to(mouth) < SWALLOW:
		_swallow(shoal, runner)
		_carried.erase(body.id)
		body.state = ShoalBody.State.FREE
		shoal.swarm.knock(body.i, -way * 160.0)
	return true


## The nearest one nobody has hold of.
func _nearest(swarm: SwarmSim, at: Vector2) -> int:
	var best: int = -1
	var best_far: float = INF
	for id: int in herd:
		if not _index.has(id) or _carried.values().has(id):
			continue
		var far: float = swarm.positions[_index[id]].distance_to(at)
		if far < best_far:
			best = id
			best_far = far
	return best


## One of the swarm: after the light, then milling in the pen.
func _run(shoal: Shoal, i: int, k: int) -> void:
	var turn: float = k * 2.4
	var far: float = PEN * 0.8 * sqrt(float(k % 24 + 1) / 24.0)
	var mill: float = sin(seconds * 2.0 + k) * 0.5
	var goal: Vector2 = den + Vector2.from_angle(turn + mill) * far
	_go(shoal, i, goal, RUNNER_SPEED, shoal.swarm.positions[i].angle_to_point(goal))


## She also helps herself to whatever is nearest.
func _feed(shoal: Shoal, delta: float) -> void:
	_bite_wait -= delta
	if shoal.her == null or not shoal.her.is_eating() or _bite_wait > 0.0:
		return
	_bite_wait = shoal.def.eat_seconds
	var mouth: Vector2 = shoal.her.at + Vector2.from_angle(shoal.her.facing) * MOUTH
	var id: int = _nearest(shoal.swarm, mouth)
	if id >= 0 and shoal.swarm.positions[_index[id]].distance_to(mouth) < PEN:
		_swallow(shoal, _index[id])


## Not a kill of the player's: no threat and no loot.
func _swallow(shoal: Shoal, i: int) -> void:
	var id: int = shoal.swarm.ids[i]
	shoal.eaten.append(id)
	herd.remove_at(herd.find(id))
	_index.erase(id)
	shoal.her.belly += 1
	shoal.say(&"her_eats", shoal.swarm.positions[i])
