class_name Shoal
extends RefCounted
## Her and her pack in one raid (Stage 16): who is here, what befalls them, and
## what the raid must show and play. They are ordinary swarm creatures, so every
## gun works on them; this only decides where they go and what gets through to
## them. Pure: RaidShoal feeds it the player and carries out what it asks.

const HER := "her"

var def: ShoalDef
var swarm: SwarmSim
var ground: ShoalGround
var prey := ShoalPrey.new()
var pack := ShoalPack.new()
## Null before she comes and once she is dead.
var her: ShoalHer
## Time left of the pack running after her death.
var scatter: float = 0.0
var rng := RandomNumberGenerator.new()

## For the raid to carry out and clear: cues and where, a freeze (seconds), a
## shake (0 to 1), and crates broken.
var cues: Array[StringName] = []
var cue_spots := PackedVector2Array()
var freeze: float = 0.0
var shake: float = 0.0
var smashed: Array[Vector2i] = []
## Where she died this tick, INF if she did not.
var fell_at := Vector2.INF

var _by_id: Dictionary[int, ShoalBody] = { }
var _raw: bool = false
var _was_dashing: bool = false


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


## She is here, or her pack still runs from where she fell.
func is_here() -> bool:
	return her != null or not pack.bodies.is_empty()


## The ordinary horde keeps away while she lives, and while her pack scatters.
func holds_the_horde() -> bool:
	return her != null or scatter > 0.0


## Enemy i of the swarm, of creature `kind`, is one of them now.
func join(i: int, kind: String) -> void:
	var body := ShoalBody.new()
	body.id = swarm.ids[i]
	body.i = i
	body.kind = kind
	body.phase = rng.randf() * TAU
	body.left = rng.randf_range(1.0, 3.0)
	_by_id[body.id] = body
	swarm.health[i] = swarm.def_of(i).max_health
	if kind == HER:
		her = ShoalHer.new(body, def.rest_seconds)
	else:
		pack.bodies.append(body)


func step(delta: float) -> void:
	prey.settle()
	refresh()
	scatter = maxf(scatter - delta, 0.0)
	if prey.dashing and not _was_dashing:
		pack.dashed(self)
	_was_dashing = prey.dashing
	if her != null:
		her.step(self, delta)
	pack.step(self, delta)


## Finds everyone's place in the swarm again: indices move when creatures die.
func refresh() -> void:
	if _by_id.is_empty():
		return
	for body: ShoalBody in _by_id.values():
		body.i = -1
	for i: int in swarm.members("shoal"):
		if _by_id.has(swarm.ids[i]):
			_by_id[swarm.ids[i]].i = i
	for id: int in _by_id.keys():
		if _by_id[id].i < 0:
			_forget(_by_id[id])


## The player's slash went off.
func slashed(aim: Vector2, half_arc: float) -> void:
	if not is_here() or prey.gripped:
		return
	refresh()
	pack.slashed(self, aim, half_arc)


## After the swarm moved, before its dead are cleared.
func on_deaths() -> void:
	fell_at = Vector2.INF
	var bursts := PackedVector2Array()
	for k: int in swarm.death_ids.size():
		var body: ShoalBody = _by_id.get(swarm.death_ids[k])
		if body == null:
			continue
		if body.kind == HER:
			_fall(swarm.deaths[k])
		elif body.kind == "lantern" and her != null:
			bursts.append(swarm.deaths[k])
	if swarm.death_ids.size() > 0:
		refresh()
	for at: Vector2 in bursts:
		pack.dazzled(self, at)


## SwarmSim.guard: what gets through to enemy i.
func through(i: int, amount: float, direction: Vector2) -> float:
	var body: ShoalBody = _by_id.get(swarm.ids[i])
	if body == null:
		return amount
	var slash: bool = swarm.hit_how == GoreSplats.How.SLASH
	if body.kind == HER:
		var most: float = swarm.def_of(i).max_health
		return her.soak(def, swarm.health[i], most, amount, slash, _raw)
	if _raw:
		return amount
	if her == null:
		return amount * 3.0
	if body.state == ShoalBody.State.FLY:
		return 0.0
	if body.kind == "tug" and not slash and body.is_up() and direction != Vector2.ZERO:
		if absf(angle_difference(swarm.facings[i], direction.angle() + PI)) < 1.25:
			body.ping = 0.1
			return amount * def.shell_scale
	return amount


## Hurts one of them past shell and hide.
func strike(body: ShoalBody, amount: float, way: Vector2) -> void:
	_raw = true
	swarm.hit_source = 0
	swarm.damage(body.i, amount, way)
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
	freeze = 0.0
	shake = 0.0


func _fall(at: Vector2) -> void:
	fell_at = at
	her = null
	scatter = def.scatter_seconds
	prey.gripped = false
	pack.hook = null
	pack.helper = null
	for body: ShoalBody in pack.bodies:
		body.set_to(ShoalBody.State.FREE, 0.0)
		body.daze = 0.0
	say(&"her_dies", at)
	jolt(0.12, 1.0)


func _forget(body: ShoalBody) -> void:
	_by_id.erase(body.id)
	pack.bodies.erase(body)
	if pack.hook == body:
		pack.hook = null
	if pack.helper == body:
		pack.helper = null
	if her != null and her.body == body:
		her = null
		prey.gripped = false
