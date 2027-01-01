class_name ScorpionBody
extends RefCounted
## The Scorpion itself. It screams, charges you through the swarm, then picks an attack
## for how far you are and which pieces it still has: every one is warned of by its pose
## and a sound, and it goes dead still just before it lands. Shoot a side and the piece there comes off for
## good; it runs, and comes back smaller, faster and worse. The third time it dies. Its
## health does not come back.

enum State {
	STALK,
	WIND, ## The warning: it follows you, then locks.
	STRIKE,
	STUCK, ## After an attack. `is_open` while its blade is in the floor.
	SHRIEK,
	CHARGE, ## On its way in, through whatever stands there.
	LEAVE,
}
enum Piece {
	NONE = -1,
	CLUB,
	GLAND,
}

## Its health goes in this many parts, one for each hunt.
const PARTS := 3
## How fast a warning winds up: quick at first, then held.
const WINDS := 0.4
## The side of it each piece is on: the club to its right, the glands to its left.
const SIDES: Array[float] = [1.0, -1.0]
## It turns on you slowly, so you can get round to the side you want off it.
const TURN := 1.5
const TURN_WALKING := 6.0
## Once it has picked an attack it comes round on you much faster.
const TURN_WINDING := 3.2
## A warning stops following you this long before it lands.
const LOCK := 0.3
## However angry it gets, no warning is shorter.
const LEAST_WARNING := 0.5
## The size of it in each hunt; its reach shrinks with it.
const SIZES: Array[float] = [1.0, 0.86, 0.7]
const SWEEP_HALF := 1.25
const CUT_HALF := 1.05
const SPRAY_HALF := 0.5
const STAB_WIDE := 11.0
const RAM_WIDE := 26.0
const RAM_FAR := 340.0
const RAM_FROM := 105.0
const SPRAY_SEEN := 120.0
## You cannot stand nearer than this.
const BULK := 40.0
## It walks no nearer than this.
const CLOSE := 64.0
## What it runs into, it crushes.
const TREAD := 34.0
const CUTS := 3
const CUT_STEP := 34.0
## It springs that far forward in the last moment before a cut.
const SPRING := 0.1
## The attacks it comes on with while it winds them up: walking away is not enough.
const PRESSING: Array[ScorpionAttack.Kind] = [
	ScorpionAttack.Kind.SWEEP,
	ScorpionAttack.Kind.CUT,
	ScorpionAttack.Kind.STAB,
]
const SHOVES: Array[float] = [640.0, 320.0, 260.0, 0.0, 0.0, 560.0]
const STRIKES: Array[float] = [0.2, 0.14, 0.12, 0.3, 0.15, 2.0]
const RECOVERS: Array[float] = [0.55, 0.35, 0.0, 0.35, 0.3, 0.8]
const HIT_A_WALL := 1.4
## It is in the level this long before it sets off: it has already roared.
const ENTERS := 0.1
const SCREAM_REACH := 210.0
const SCREAM := 560.0
## Hurt enough this soon after it turns on you, it stays and fights.
const TOO_SOON := 5.0
const ARRIVES := 170.0
const LONGEST_CHARGE := 7.0
const LEAVE_PACE := 2.0
const LONGEST_LEAVE := 14.0
const THERE := 40.0
const DRIP := 30.0
const ROUTE_EVERY := 0.1
const STRIDE := 42.0

## Its stable id in the swarm, and its index this tick.
var id: int = 0
var i: int = -1
var at := Vector2.ZERO
var facing: float = 0.0
var state: State = State.STALK
var left: float = 0.0
## How long the state was set for.
var full: float = 1.0
## Pieces lost: 0, 1 or 2.
var tier: int = 0
var has: Array[bool] = [true, true]
## How much each piece has taken.
var worn: Array[float] = [0.0, 0.0]
## What it is doing, or about to. Null while it only walks.
var attack: ScorpionAttack
var locked: bool = false
var is_open: bool = false
## The side its tail cuts from, 1 or -1: it changes with every cut.
var swing: float = 1.0
## The one of the swarm it holds up, ready to throw.
var held: ScorpionFlung
## Its health while it is out of the level.
var health_left: float = 0.0
## It has reached where it was going.
var arrived: bool = false

var _hunted: float = 0.0
var _charge_next: bool = false
var _coming_off: Piece = Piece.NONE
var _last: int = -1
var _more: int = 0
var _hit: bool = false
var _way := Vector2.ZERO
var _route_wait: float = 0.0
var _drip: float = 0.0
var _stride: float = STRIDE
var _ram_left: float = 0.0


func come(scorpion: Scorpion) -> void:
	_hunted = 0.0
	_drop_all()
	arrived = false
	_charge_next = true
	facing = at.angle_to_point(scorpion.prey.at)
	scorpion.swarm.facings[i] = facing
	_enter(State.SHRIEK, ENTERS)
	scorpion.say(&"scorpion_enters", at)
	scorpion.jolt(0.0, 0.8)


func size() -> float:
	return SIZES[tier]


## Here and past its entrance, and not running away.
func is_fighting() -> bool:
	return state in [State.STALK, State.WIND, State.STRIKE, State.STUCK]


## 0 to 1 through a warning.
func wound() -> float:
	return clampf(1.0 - left / full, 0.0, 1.0) if state == State.WIND else 0.0


func step(scorpion: Scorpion, delta: float) -> void:
	var swarm: SwarmSim = scorpion.swarm
	at = swarm.positions[i]
	facing = swarm.facings[i]
	swarm.holding[i] = 1
	swarm.drives[i] = Vector2.ZERO
	if _coming_off != Piece.NONE:
		_lose(scorpion)
	left -= delta
	_hunted += delta if state != State.CHARGE and not _charge_next else 0.0
	match state:
		State.STALK:
			_stalk(scorpion, delta)
		State.WIND:
			_wind(scorpion, delta)
		State.STRIKE:
			_strike_on(scorpion, delta)
		State.STUCK:
			if _more > 0:
				_chase(scorpion, delta)
			if left <= 0.0:
				_after(scorpion)
		State.SHRIEK:
			_shriek_on(scorpion)
		State.CHARGE:
			_charge(scorpion, delta)
		State.LEAVE:
			_go(scorpion, scorpion.lair, delta)
			arrived = arrived or left <= 0.0 or at.distance_to(scorpion.lair) < THERE
	swarm.facings[i] = facing
	_tread_on(scorpion)
	_keep_off(scorpion)


## What is left of a hit on it. The side it comes from wears that piece; a piece coming
## off stops everything until it has.
func soak(
	def: ScorpionDef,
	health: float,
	most: float,
	amount: float,
	slash: bool,
	direction: Vector2,
) -> float:
	if _coming_off != Piece.NONE or state == State.SHRIEK:
		return 0.0
	var side: Piece = side_of(direction)
	var dealt: float = amount * minf(def.hide_scale + def.hide_worn * tier, 2.0)
	if is_open:
		dealt = amount * (def.open_slash_scale if slash else def.open_scale)
	elif tier == PARTS - 1:
		dealt = amount * def.last_hide
	elif side != Piece.NONE and not has[side]:
		dealt = maxf(dealt, amount) # Torn meat: no plates there.
	if tier >= PARTS - 1:
		return dealt
	var part: float = part_of(def, most, tier)
	var floor_at: float = part_of(def, most, 1) * (PARTS - 1 - tier)
	if side != Piece.NONE and has[side]:
		worn[side] += dealt
	var off: bool = side != Piece.NONE and has[side] and worn[side] >= part * def.piece_share
	if off or health - dealt <= floor_at:
		_coming_off = side if off else _most_worn()
		return maxf(health - floor_at, 0.0)
	return dealt


## The health that `hunt` (0 to 2) costs it, out of `most`.
static func part_of(def: ScorpionDef, most: float, hunt: int) -> float:
	var first: float = most / (1.0 + def.later_hunts * (PARTS - 1))
	return first if hunt == 0 else first * def.later_hunts


## Which side a hit travelling `direction` lands on.
func side_of(direction: Vector2) -> Piece:
	if direction == Vector2.ZERO:
		return Piece.NONE
	return Piece.CLUB if Vector2.from_angle(facing).cross(-direction) >= 0.0 else Piece.GLAND


func _most_worn() -> Piece:
	if not has[Piece.CLUB]:
		return Piece.GLAND
	if not has[Piece.GLAND] or worn[Piece.CLUB] >= worn[Piece.GLAND]:
		return Piece.CLUB
	return Piece.GLAND


func _enter(next: State, seconds: float) -> void:
	state = next
	left = seconds
	full = maxf(seconds, 0.001)
	is_open = false


func _drop_all() -> void:
	attack = null
	held = null
	locked = false
	_more = 0


## Out of here, bleeding all the way.
func leave(scorpion: Scorpion) -> void:
	_drop_all()
	arrived = false
	_route_wait = 0.0
	_enter(State.LEAVE, LONGEST_LEAVE)
	scorpion.left_now = true
	scorpion.say(&"her_leaves", at)


## A piece flies off the side you shot, and it shrieks.
func _lose(scorpion: Scorpion) -> void:
	var piece: Piece = _coming_off
	_coming_off = Piece.NONE
	var out := Vector2.from_angle(facing + SIDES[piece] * 0.95)
	var gone := Scorpion.Lost.new()
	gone.piece = piece
	gone.hunt = tier
	gone.facing = facing
	gone.from = at
	gone.to = at + out * scorpion.ground.run_up(at, out, 70.0)
	scorpion.lost.append(gone)
	scorpion.torn.append(at + out * scorpion.ground.run_up(at, out, 110.0))
	scorpion.torn_pieces.append(piece)
	has[piece] = false
	tier += 1
	scorpion.say(&"scorpion_torn", at)
	scorpion.say(&"her_shriek", at)
	scorpion.jolt(0.14, 1.0)
	if state == State.LEAVE:
		return
	_drop_all()
	_enter(State.SHRIEK, 0.9)
	if at.distance_to(scorpion.prey.at) < SCREAM_REACH:
		scorpion.prey.fling(at.direction_to(scorpion.prey.at) * SCREAM)


func _shriek_on(scorpion: Scorpion) -> void:
	if left > 0.0:
		return
	if _charge_next:
		_charge_next = false
		scorpion.set_off = true
		_enter(State.CHARGE, LONGEST_CHARGE)
	elif _hunted > TOO_SOON:
		leave(scorpion)
	else:
		_enter(State.STALK, _rest(scorpion) * 0.6)


func _rest(scorpion: Scorpion) -> float:
	return scorpion.def.rest_seconds * maxf(1.0 - scorpion.def.rest_meaner * tier, 0.1)


func _turning() -> float:
	return TURN * (1.0 + 0.5 * tier)


func _speed(scorpion: Scorpion) -> float:
	return scorpion.swarm.def_of(i).move_speed * (1.0 + scorpion.def.meaner * tier)


## Straight at you, through crates and swarm alike.
func _charge(scorpion: Scorpion, delta: float) -> void:
	var prey: Vector2 = scorpion.prey.at
	var seen: bool = scorpion.ground.open(at, prey)
	var speed: float = _speed(scorpion) * scorpion.def.charge_scale
	_walk(scorpion, prey, seen, speed, TURN_WALKING, delta)
	if left <= 0.0 or (seen and at.distance_to(prey) < ARRIVES):
		scorpion.say(&"her_comes", at)
		scorpion.jolt(0.06, 0.8)
		_enter(State.STALK, 0.5)


## It can go one way and face another: it scuttles.
func _walk(
	scorpion: Scorpion,
	to: Vector2,
	seen: bool,
	speed: float,
	turn: float,
	delta: float,
) -> void:
	var way: Vector2 = at.direction_to(to) if seen else scorpion.ground.way(at, to)
	if way != Vector2.ZERO:
		_turn(way.angle(), turn * delta)
	scorpion.swarm.drives[i] = way * speed
	_plough(scorpion)
	_footfall(scorpion, speed * delta, at.distance_to(to))


## Walks the level to `to`, bleeding.
func _go(scorpion: Scorpion, to: Vector2, delta: float) -> void:
	_route_wait -= delta
	if _route_wait <= 0.0:
		_route_wait = ROUTE_EVERY
		var seen: bool = scorpion.ground.open(at, to)
		_way = at.direction_to(to) if seen else scorpion.ground.route(at, to)
	if at.distance_to(to) < 8.0:
		return
	var speed: float = _speed(scorpion) * LEAVE_PACE
	_turn(_way.angle(), TURN_WALKING * delta)
	scorpion.swarm.drives[i] = _way * speed
	_plough(scorpion)
	_footfall(scorpion, speed * delta, at.distance_to(scorpion.prey.at))
	_drip -= speed * delta
	if _drip <= 0.0:
		_drip = DRIP
		scorpion.drips.append(at)


## It goes through crates, not round them.
func _plough(scorpion: Scorpion) -> void:
	scorpion.smashed.append_array(scorpion.ground.crates(at, SwarmSim.DRIVEN_WIDTH + 6.0))


## On the move, it crushes whatever of the swarm is in the way.
func _tread_on(scorpion: Scorpion) -> void:
	var swarm: SwarmSim = scorpion.swarm
	var going: Vector2 = swarm.drives[i]
	if going == Vector2.ZERO:
		return
	var near: float = TREAD * size()
	for j: int in swarm.count:
		if swarm.positions[j].distance_squared_to(at) < near * near and scorpion.is_common(j):
			scorpion.crush(j, going.normalized())
			scorpion.say(&"her_eats", swarm.positions[j])
			scorpion.jolt(0.0, 0.2)


func _keep_off(scorpion: Scorpion) -> void:
	if state in [State.CHARGE, State.LEAVE, State.STRIKE] or scorpion.prey.dashing:
		return
	var off: Vector2 = scorpion.prey.at - at
	var near: float = BULK * size()
	if off.length() < near:
		scorpion.prey.push += off.normalized() * (near - off.length())


func _turn(to: float, most: float) -> void:
	facing += clampf(angle_difference(facing, to), -most, most)


## You hear and feel each step, more the nearer it is.
func _footfall(scorpion: Scorpion, gone: float, far: float) -> void:
	_stride -= gone
	if _stride > 0.0:
		return
	_stride = STRIDE
	scorpion.say(&"her_step", at)
	scorpion.jolt(0.0, clampf(0.25 - far / 1400.0, 0.0, 0.2))


func _stalk(scorpion: Scorpion, delta: float) -> void:
	var prey: Vector2 = scorpion.prey.at
	var far: float = at.distance_to(prey)
	var seen: bool = scorpion.ground.open(at, prey)
	if not seen or far > CLOSE:
		_walk(scorpion, prey, seen, _speed(scorpion), _turning() if seen else TURN_WALKING, delta)
	else:
		_turn(at.angle_to_point(prey), _turning() * delta)
	if left > 0.0 or not scorpion.ground.lane(at, prey):
		return
	var open_to_it: Array[ScorpionAttack.Kind] = choices(scorpion, far)
	if open_to_it.is_empty():
		return
	_start(scorpion, open_to_it[scorpion.rng.randi() % open_to_it.size()])


## What it can do from `far` with the pieces it has, never the same twice running if
## there is anything else.
func choices(scorpion: Scorpion, far: float) -> Array[ScorpionAttack.Kind]:
	var found: Array[ScorpionAttack.Kind] = []
	var def: ScorpionDef = scorpion.def
	if far < def.sweep_reach * size() and has[Piece.CLUB]:
		found.append(ScorpionAttack.Kind.SWEEP)
	if far < def.cut_reach + CUT_STEP and (tier == PARTS - 1 or not has[Piece.CLUB]):
		found.append(ScorpionAttack.Kind.CUT)
	if far < def.stab_reach * size():
		found.append(ScorpionAttack.Kind.STAB)
	if far > RAM_FROM and far < RAM_FAR:
		found.append(ScorpionAttack.Kind.RAM)
	if far > RAM_FROM and far < RAM_FAR and has[Piece.GLAND]:
		found.append(ScorpionAttack.Kind.SPRAY)
	if far > RAM_FROM * 0.7 and far < RAM_FAR and tier == 1 and scorpion.fodder() >= 0:
		found.append(ScorpionAttack.Kind.THROW)
	if found.size() > 1:
		found.erase(_last)
	return found


func _start(scorpion: Scorpion, kind: ScorpionAttack.Kind) -> void:
	_last = kind
	_more = CUTS - 1 if kind == ScorpionAttack.Kind.CUT and tier == PARTS - 1 else 0
	if kind == ScorpionAttack.Kind.THROW:
		held = scorpion.pick_up(scorpion.fodder())
	_warn(scorpion, kind, 1.0)


## The warning starts. `hurry` shortens it, down to the least that is fair.
func _warn(scorpion: Scorpion, kind: ScorpionAttack.Kind, hurry: float) -> void:
	var def: ScorpionDef = scorpion.def
	var waits: Array[float] = [
		def.sweep_windup,
		def.cut_windup,
		def.stab_windup,
		def.spray_windup,
		def.throw_windup,
		def.ram_windup,
	]
	attack = ScorpionAttack.new()
	attack.kind = kind
	swing = -swing
	locked = false
	_shape(scorpion)
	_enter(State.WIND, maxf(waits[kind] * hurry * (1.0 - def.meaner * 0.5 * tier), LEAST_WARNING))
	var sounds: Array[StringName] = [
		&"scorpion_club",
		&"scorpion_blade",
		&"scorpion_blade",
		&"scorpion_gland",
		&"scorpion_snatch",
		&"scorpion_ram",
	]
	scorpion.say(sounds[kind], at)


## Sets the ground the attack covers from where it stands and where you are heading.
func _shape(scorpion: Scorpion) -> void:
	var def: ScorpionDef = scorpion.def
	attack.from = at
	attack.way = Vector2.from_angle(facing)
	match attack.kind:
		ScorpionAttack.Kind.SWEEP:
			attack.reach = def.sweep_reach * size()
			attack.half = SWEEP_HALF
		ScorpionAttack.Kind.CUT:
			attack.reach = def.cut_reach
			attack.half = CUT_HALF
		ScorpionAttack.Kind.STAB:
			attack.reach = scorpion.ground.run_up(at, attack.way, def.stab_reach * size())
			attack.half = STAB_WIDE
		ScorpionAttack.Kind.SPRAY:
			attack.reach = SPRAY_SEEN
			attack.half = SPRAY_HALF
		ScorpionAttack.Kind.THROW:
			var led: Vector2 = scorpion.prey.velocity * def.lead * (LOCK + Scorpion.LOB_SECONDS)
			attack.spot = scorpion.ground.ahead(scorpion.prey.at, led)
			attack.reach = def.throw_radius
		ScorpionAttack.Kind.RAM:
			attack.reach = scorpion.ground.run_up(at, attack.way, RAM_FAR)
			attack.half = RAM_WIDE


func _wind(scorpion: Scorpion, delta: float) -> void:
	if left > LOCK:
		_turn(at.angle_to_point(_aim(scorpion)), TURN_WINDING * (1.0 + 0.4 * tier) * delta)
		_press(scorpion)
		_shape(scorpion)
	elif not locked:
		locked = true
		scorpion.say(&"her_lock", at)
	elif left <= SPRING and attack.kind == ScorpionAttack.Kind.CUT:
		scorpion.swarm.drives[i] = attack.way * CUT_STEP / SPRING
		attack.from = at
	if left <= 0.0:
		_strike(scorpion)


## Where you will be when this attack lands, as well as it can guess: better each hunt.
func _aim(scorpion: Scorpion) -> Vector2:
	var prey: ScorpionPrey = scorpion.prey
	var far: float = at.distance_to(prey.at)
	var takes: float = LOCK
	if attack.kind == ScorpionAttack.Kind.RAM:
		takes += far / scorpion.def.ram_speed
	elif attack.kind == ScorpionAttack.Kind.SPRAY:
		takes += far / scorpion.def.spray_speed
	var guess: float = minf(scorpion.def.lead + scorpion.def.lead_meaner * tier, 1.0)
	return scorpion.ground.ahead(prey.at, prey.velocity * guess * takes)


## It keeps coming at you as it winds up a blow, until it locks.
func _press(scorpion: Scorpion) -> void:
	var prey: Vector2 = scorpion.prey.at
	if not PRESSING.has(attack.kind) or at.distance_to(prey) < BULK * size() + 8.0:
		return
	if scorpion.ground.open(at, prey):
		var share: float = scorpion.def.press + scorpion.def.press_meaner * tier
		scorpion.swarm.drives[i] = at.direction_to(prey) * _speed(scorpion) * share
		_plough(scorpion)


func _strike(scorpion: Scorpion) -> void:
	var def: ScorpionDef = scorpion.def
	_hit = false
	_enter(State.STRIKE, STRIKES[attack.kind])
	match attack.kind:
		ScorpionAttack.Kind.SWEEP:
			_blow(scorpion, def.sweep_damage, &"scorpion_swing", 0.7)
		ScorpionAttack.Kind.CUT:
			_blow(scorpion, def.cut_damage, &"scorpion_slice", 0.3)
		ScorpionAttack.Kind.STAB:
			_blow(scorpion, def.stab_damage, &"scorpion_stab", 0.6)
		ScorpionAttack.Kind.SPRAY:
			_spray(scorpion)
		ScorpionAttack.Kind.THROW:
			scorpion.throw(held, attack)
			scorpion.say(&"her_leap", at)
			held = null
		ScorpionAttack.Kind.RAM:
			_ram_left = attack.reach
			scorpion.say(&"her_leap", at)


func _blow(scorpion: Scorpion, damage: float, sound: StringName, shake: float) -> void:
	scorpion.say(sound, at)
	var hit: bool = scorpion.land(attack, damage, SHOVES[attack.kind])
	scorpion.jolt(0.07 if hit else 0.03, shake + (0.3 if hit else 0.0))


## A fan of shots; whatever stands in front of the glands is burnt away.
func _spray(scorpion: Scorpion) -> void:
	var shots: int = scorpion.def.spray_shots
	scorpion.say(&"scorpion_spray", at)
	scorpion.land(attack, 0.0, 0.0)
	for k: int in shots:
		var turn: float = lerpf(-SPRAY_HALF, SPRAY_HALF, (k + 0.5) / shots)
		var way: Vector2 = attack.way.rotated(turn)
		scorpion.shots.append(at + way * 30.0)
		scorpion.shot_ways.append(way)


func _strike_on(scorpion: Scorpion, delta: float) -> void:
	if attack.kind == ScorpionAttack.Kind.RAM:
		_ram_on(scorpion, delta)
	elif left <= 0.0:
		_recover(scorpion, RECOVERS[attack.kind])


## Down the lane it marked. Running out of room into a wall stuns it.
func _ram_on(scorpion: Scorpion, delta: float) -> void:
	var speed: float = scorpion.def.ram_speed
	scorpion.swarm.drives[i] = attack.way * speed
	_plough(scorpion)
	scorpion.smashed.append_array(
		scorpion.ground.crates(at + attack.way * RAM_WIDE, SwarmSim.DRIVEN_WIDTH),
	)
	_ram_left -= speed * delta
	var prey: ScorpionPrey = scorpion.prey
	var near: float = RAM_WIDE + Scorpion.PLAYER_RADIUS
	if not _hit and not prey.dashing and at.distance_to(prey.at) < near:
		_hit = true
		prey.hurt(scorpion.def.ram_damage)
		prey.fling(attack.way * SHOVES[attack.kind])
		scorpion.say(&"scorpion_swing", at)
		scorpion.jolt(0.08, 1.0)
	if _ram_left > 0.0 and left > 0.0:
		return
	var walled: bool = attack.reach < RAM_FAR
	_recover(scorpion, HIT_A_WALL if walled else RECOVERS[attack.kind])
	is_open = walled
	if walled:
		scorpion.say(&"her_land", at)
		scorpion.jolt(0.06, 0.9)


func _recover(scorpion: Scorpion, seconds: float) -> void:
	var stabbed: bool = attack.kind == ScorpionAttack.Kind.STAB
	_enter(State.STUCK, scorpion.def.stuck_seconds if stabbed else seconds)
	is_open = stabbed


## Between the cuts of a run it stays on you.
func _chase(scorpion: Scorpion, delta: float) -> void:
	var prey: Vector2 = scorpion.prey.at
	_turn(at.angle_to_point(prey), TURN_WINDING * (1.0 + 0.4 * tier) * delta)
	if at.distance_to(prey) > CLOSE * size() and scorpion.ground.open(at, prey):
		scorpion.swarm.drives[i] = at.direction_to(prey) * _speed(scorpion)


## The next cut of a run of them, or back to walking.
func _after(scorpion: Scorpion) -> void:
	var near: float = scorpion.def.cut_reach + CUT_STEP * 2.0
	if _more > 0 and at.distance_to(scorpion.prey.at) < near:
		_more -= 1
		_turn(at.angle_to_point(_aim(scorpion)), PI)
		_warn(scorpion, ScorpionAttack.Kind.CUT, 0.7)
		return
	attack = null
	_more = 0
	_enter(State.STALK, _rest(scorpion) * scorpion.rng.randf_range(0.85, 1.15))
