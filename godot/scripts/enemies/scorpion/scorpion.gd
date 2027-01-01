class_name Scorpion
extends RefCounted
## The Scorpion, the stalker, in one raid (Stage 16): whether it is here or on its way
## back, what gets through its hide, what it does to the swarm, and what the raid must
## show and play. It is an ordinary swarm creature, so every gun works on it; this only
## decides what it does. Pure: RaidScorpion feeds it the player and carries out what it
## asks. It does not care about the swarm: everything it does kills them too.

const ID := "scorpion"
## The creatures that freeze at its scream and die under it; the rest it leaves alone.
const COMMON: Array[String] = [
	"swarmer",
	"spitter",
	"drifter",
	"brute",
	"bloater",
	"lasso",
	"howler",
]
const CRUSH := 99999.0
const PLAYER_RADIUS := 9.0
## The most bodies one swing sends flying.
const FLUNG_MOST := 5
const FLUNG_FAR := 190.0
const THROW_FROM := 170.0
const LOB_SECONDS := 0.75
## What a throw does to the swarm it lands on.
const LOB_CRUSH := 80.0
## A piece it has lost comes to rest after this long.
const PIECE_SECONDS := 0.6


## A piece blown off it, flying and then lying where it fell.
class Lost:
	extends RefCounted
	var piece: int = 0
	var hunt: int = 0
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var facing: float = 0.0
	var gone: float = 0.0


var def: ScorpionDef
var swarm: SwarmSim
var ground: ScorpionGround
var prey := ScorpionPrey.new()
## Null before it comes, while it is off licking its wounds, and once it is dead.
var body: ScorpionBody
## The body while it is out of the level, hurt as it left, and how long until it is back.
var away: ScorpionBody
var back_in: float = 0.0
## It has roared and is on its way, and how long until it comes in.
var coming: bool = false
var arrives_in: float = 0.0
## Its time away is this much of the usual (the Sixth Deepening).
var rest_scale: float = 1.0
## Where it runs to when it is fended off.
var lair := Vector2.ZERO
var flung: Array[ScorpionFlung] = []
var lost: Array[Lost] = []
var rng := RandomNumberGenerator.new()
## Seconds it has fought you in each hunt, and whether you killed it (the dev run log).
var fought := PackedFloat32Array([0.0, 0.0, 0.0])
var killed: bool = false

## For the raid to carry out and clear: cues and where, a freeze (seconds), a shake
## (0 to 1), crates broken, and shots fired (where from, and which way).
var cues: Array[StringName] = []
var cue_spots := PackedVector2Array()
var freeze: float = 0.0
var shake: float = 0.0
var smashed: Array[Vector2i] = []
var shots := PackedVector2Array()
var shot_ways := PackedVector2Array()
## Where its blood fell, and where a piece came off it.
var drips := PackedVector2Array()
var torn := PackedVector2Array()
## Which piece that was (ScorpionBody.Piece), one for each of `torn`.
var torn_pieces := PackedInt32Array()
## It roared, still out of sight; it starts to come; it turned to go; it died.
var screamed: bool = false
var set_off: bool = false
var left_now: bool = false
var died: bool = false
## Where it died.
var fell_at := Vector2.ZERO


func _init(
	scorpion_def: ScorpionDef,
	the_swarm: SwarmSim,
	grid: RoomGrid,
	field: FlowField,
	rng_seed: int,
) -> void:
	def = scorpion_def
	swarm = the_swarm
	ground = ScorpionGround.new(grid, field, swarm)
	rng.seed = rng_seed


## Alive, in the level or out of it, or about to be.
func is_here() -> bool:
	return body != null or away != null or coming


## From its roar until it turns to go.
func is_hunting() -> bool:
	return coming or body != null and body.state != ScorpionBody.State.LEAVE


## The share of the usual horde that keeps coming.
func horde_share() -> float:
	return def.horde_share if is_hunting() else 1.0


## The hunt starts here: a roar from somewhere in the hulk, and nothing to see yet. It
## may come in once `arrives_in` runs out.
func announce() -> void:
	arrives_in = def.roar_seconds if away == null else def.roar_again_seconds
	coming = true
	screamed = true
	say(&"her_scream", prey.at)
	jolt(0.0, 1.0)


## Enemy i of the swarm is the Scorpion from now on, and it comes straight at you.
func join(i: int) -> void:
	coming = false
	if away != null:
		body = away
		away = null
		swarm.health[i] = body.health_left
	else:
		body = ScorpionBody.new()
		swarm.health[i] = swarm.def_of(i).max_health
	body.id = swarm.ids[i]
	body.i = i
	body.at = swarm.positions[i]
	body.come(self)


## Out of the level, to come back as hurt as it is. Each time it is quicker.
func send_away() -> void:
	body.health_left = swarm.health[body.i]
	away = body
	body = null
	back_in = def.return_seconds * maxf(1.0 - def.return_sooner * (away.tier - 1), 0.2)
	back_in *= rest_scale


## A pod is set off: it is not going to let you leave.
func hurry() -> void:
	back_in = minf(back_in, def.pod_return_seconds)


func step(delta: float) -> void:
	prey.settle()
	refresh()
	for piece: Lost in lost:
		piece.gone = minf(piece.gone + delta, PIECE_SECONDS)
	if coming:
		arrives_in -= delta
	elif away != null:
		back_in -= delta
	if body != null:
		if body.is_fighting():
			fought[body.tier] += delta
		body.step(self, delta)
	_fly(delta)


## Finds its place in the swarm again: indices move when creatures die.
func refresh() -> void:
	if body == null:
		return
	body.i = -1
	for i: int in swarm.members("stalker"):
		if swarm.ids[i] == body.id:
			body.i = i
	if body.i < 0:
		body = null


## After the swarm moved, before its dead are cleared.
func on_deaths() -> void:
	if body == null or not swarm.death_ids.has(body.id):
		return
	fell_at = swarm.deaths[swarm.death_ids.find(body.id)]
	say(&"her_dies", fell_at)
	jolt(0.12, 1.0)
	body = null
	died = true
	killed = true


## "14 22 19 killed": seconds of each hunt so far; blank if it never came.
func words() -> String:
	var out := PackedStringArray()
	for seconds: float in fought:
		if seconds > 0.0:
			out.append(str(roundi(seconds)))
	if killed:
		out.append("killed")
	return " ".join(out)


## SwarmSim.guard: what gets through to enemy i.
func through(i: int, amount: float, direction: Vector2) -> float:
	if body == null or swarm.ids[i] != body.id:
		return amount
	var slash: bool = swarm.hit_how == GoreSplats.How.SLASH
	var most: float = swarm.def_of(i).max_health
	return body.soak(def, swarm.health[i], most, amount, slash, direction)


func is_common(i: int) -> bool:
	return (
		swarm.health[i] > 0.0 and COMMON.has(swarm.def_of(i).id.trim_prefix(EnemyDef.elite_id("")))
	)


## Kills one of the swarm. Not your kill: it drops its loot but adds no threat.
func crush(i: int, direction: Vector2, amount: float = CRUSH) -> void:
	swarm.hit_source = SwarmSim.BY_THE_STALKER
	swarm.damage(i, amount, direction)
	swarm.hit_source = 0


## Carries out an attack on you and on every one of the swarm it covers. The club
## sends some of them flying. True if it hit you.
func land(attack: ScorpionAttack, damage: float, shove: float) -> bool:
	var sent: int = 0
	for i: int in swarm.count:
		var at: Vector2 = swarm.positions[i]
		if not is_common(i) or not attack.touches(at, swarm.radius_of(i)):
			continue
		var off: Vector2 = attack.from.direction_to(at)
		if attack.kind == ScorpionAttack.Kind.SWEEP and sent < FLUNG_MOST:
			sent += 1
			_send(i, at + off * FLUNG_FAR)
		crush(i, off)
	if prey.dashing or not attack.touches(prey.at, PLAYER_RADIUS):
		_reward_a_close_call(attack)
		return false
	prey.hurt(damage)
	prey.fling(attack.from.direction_to(prey.at) * shove)
	return true


## Only just out of it, with no dash left: you get the dash back.
func _reward_a_close_call(attack: ScorpionAttack) -> void:
	if prey.spent and attack.touches(prey.at, PLAYER_RADIUS + 26.0):
		prey.dash_back = true
		say(&"her_dodged", prey.at)


## The nearest of the swarm it could pick up, or -1.
func fodder() -> int:
	var best: int = -1
	var nearest: float = THROW_FROM * THROW_FROM
	for i: int in swarm.count:
		var far: float = swarm.positions[i].distance_squared_to(body.at)
		if far < nearest and is_common(i):
			nearest = far
			best = i
	return best


## Takes enemy i in hand, to throw.
func pick_up(i: int) -> ScorpionFlung:
	var held: ScorpionFlung = _body_of(i)
	swarm.take_away(i)
	swarm.reindex()
	refresh()
	return held


func throw(held: ScorpionFlung, attack: ScorpionAttack) -> void:
	held.from = body.at
	held.to = attack.spot
	held.mark = attack
	held.full = LOB_SECONDS
	held.gone = 0.0
	held.damage = def.throw_damage
	held.step(0.0)
	flung.append(held)


func _send(i: int, to: Vector2) -> void:
	var low: ScorpionFlung = _body_of(i)
	var way: Vector2 = low.from.direction_to(to)
	low.to = low.from + way * ground.run_up(low.from, way, low.from.distance_to(to))
	low.damage = def.flung_damage
	flung.append(low)


func _body_of(i: int) -> ScorpionFlung:
	var made := ScorpionFlung.new()
	made.type = swarm.types[i]
	made.look = swarm.variants[i]
	made.from = swarm.positions[i]
	made.at = made.from
	return made


func _fly(delta: float) -> void:
	for body_in_air: ScorpionFlung in flung:
		body_in_air.step(delta)
		if body_in_air.is_lob():
			if body_in_air.spent:
				_burst(body_in_air)
		else:
			_graze(body_in_air)
	for k: int in range(flung.size() - 1, -1, -1):
		if flung[k].spent:
			drips.append(flung[k].at)
			flung.remove_at(k)


## A low one hits the first thing it meets.
func _graze(low: ScorpionFlung) -> void:
	var way: Vector2 = low.from.direction_to(low.to)
	if not prey.dashing and low.at.distance_to(prey.at) < ScorpionFlung.LOW + PLAYER_RADIUS:
		prey.hurt(low.damage)
		low.spent = true
		say(&"her_eats", low.at)
		return
	# The ones beside it when it left the club are already dead.
	for i: int in swarm.count:
		if low.at.distance_to(swarm.positions[i]) < ScorpionFlung.LOW and is_common(i):
			crush(i, way)
			low.spent = true
			return


func _burst(lob: ScorpionFlung) -> void:
	say(&"scorpion_splat", lob.at)
	jolt(0.0, 0.35)
	for i: int in swarm.count:
		if is_common(i) and lob.mark.touches(swarm.positions[i], swarm.radius_of(i)):
			crush(i, lob.at.direction_to(swarm.positions[i]), LOB_CRUSH)
	if not prey.dashing and lob.mark.touches(prey.at, PLAYER_RADIUS):
		prey.hurt(lob.damage)
	else:
		_reward_a_close_call(lob.mark)


func say(cue: StringName, at: Vector2) -> void:
	cues.append(cue)
	cue_spots.append(at)


func jolt(seconds: float, amount: float) -> void:
	freeze = maxf(freeze, seconds)
	shake = maxf(shake, amount)


func clear_events() -> void:
	cues.clear()
	cue_spots.clear()
	smashed.clear()
	shots.clear()
	shot_ways.clear()
	drips.clear()
	torn.clear()
	torn_pieces.clear()
	screamed = false
	set_off = false
	left_now = false
	died = false
	freeze = 0.0
	shake = 0.0
