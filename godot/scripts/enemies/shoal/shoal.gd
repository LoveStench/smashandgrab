class_name Shoal
extends RefCounted
## Her, in one raid (Stage 16): whether she is here or on her way back, what gets
## through to her, and what the raid must show and play. She is an ordinary swarm
## creature, so every gun works on her; this only decides where she goes. Pure:
## RaidShoal feeds it the player and carries out what it asks. Her gang, the Shoal,
## are parked on the branch park/the-shoal.

const HER := "her"

var def: ShoalDef
var swarm: SwarmSim
var ground: ShoalGround
var prey := ShoalPrey.new()
## Null before she comes, while she is off licking her wounds, and once she is dead.
var her: ShoalHer
## Her while she is out of the level, hurt as she left it, and how long until she
## is back.
var away: ShoalHer
var back_in: float = 0.0
## Where she runs to when she is pushed back.
var lair := Vector2.ZERO
var rng := RandomNumberGenerator.new()

## For the raid to carry out and clear: cues and where, a freeze (seconds), a
## shake (0 to 1), and crates broken.
var cues: Array[StringName] = []
var cue_spots := PackedVector2Array()
var freeze: float = 0.0
var shake: float = 0.0
var smashed: Array[Vector2i] = []
## Where her blood fell.
var drips := PackedVector2Array()
## She screamed; she is through the swarm and on you; she turned to go; she died.
var screamed: bool = false
var broke_in: bool = false
var left_now: bool = false
var died: bool = false

var _raw: bool = false


func _init(
	shoal_def: ShoalDef,
	the_swarm: SwarmSim,
	grid: RoomGrid,
	field: FlowField,
	rng_seed: int,
) -> void:
	def = shoal_def
	swarm = the_swarm
	ground = ShoalGround.new(grid, field, swarm)
	rng.seed = rng_seed


## Alive, in the level or out of it.
func is_here() -> bool:
	return her != null or away != null


func is_hunting() -> bool:
	return her != null and her.state != ShoalHer.State.LEAVE


## The ordinary horde keeps away while she hunts, and is back as she turns to go.
func holds_the_horde() -> bool:
	return is_hunting()


## Enemy i of the swarm is Her from now on. She screams, then comes.
func join(i: int) -> void:
	if away != null:
		her = away
		away = null
		swarm.health[i] = her.health_left
	else:
		her = ShoalHer.new()
		swarm.health[i] = swarm.def_of(i).max_health
	her.id = swarm.ids[i]
	her.i = i
	her.at = swarm.positions[i]
	her.scream(self)


## Out of the level, to come back as hurt as she is. Each time she is quicker.
func send_away() -> void:
	her.health_left = swarm.health[her.i]
	away = her
	her = null
	back_in = def.return_seconds * maxf(1.0 - def.return_sooner * (away.tier - 1), 0.2)


## A pod is set off: she is not going to let you leave.
func hurry() -> void:
	back_in = minf(back_in, def.pod_return_seconds)


func step(delta: float) -> void:
	prey.settle()
	refresh()
	if away != null:
		back_in -= delta
	if her != null:
		her.step(self, delta)


## Finds her place in the swarm again: indices move when creatures die.
func refresh() -> void:
	if her == null:
		return
	her.i = -1
	for i: int in swarm.members("shoal"):
		if swarm.ids[i] == her.id:
			her.i = i
	if her.i < 0:
		her = null
		prey.gripped = false


## After the swarm moved, before its dead are cleared.
func on_deaths() -> void:
	if her == null or not swarm.death_ids.has(her.id):
		return
	say(&"her_dies", swarm.deaths[swarm.death_ids.find(her.id)])
	jolt(0.12, 1.0)
	her = null
	prey.gripped = false
	died = true


## SwarmSim.guard: what gets through to enemy i.
func through(i: int, amount: float, _direction: Vector2) -> float:
	if her == null or swarm.ids[i] != her.id:
		return amount
	var slash: bool = swarm.hit_how == GoreSplats.How.SLASH
	return her.soak(def, swarm.health[i], swarm.def_of(i).max_health, amount, slash, _raw)


## Hurts her past her hide.
func strike(amount: float, way: Vector2) -> void:
	_raw = true
	swarm.hit_source = 0
	swarm.damage(her.i, amount, way)
	_raw = false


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
	drips.clear()
	screamed = false
	broke_in = false
	left_now = false
	died = false
	freeze = 0.0
	shake = 0.0
