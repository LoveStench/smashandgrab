class_name RaidScorpion
extends RefCounted
## The raid's side of the Scorpion (Stage 16): brings it in from off screen and back
## again after it is fended off, tells it about the player, and carries out what it
## does to the player, the crates, the shots, the camera and the speakers. StalkerCall
## says when it first comes; F10 calls it now (dev only).

## The cause of death and hurt the run log and the gear see.
const CAUSE := "scorpion"
## Spots looked at for each arrival and each way out.
const TRIES := 6
const CRUSH_DAMAGE := 99999.0
const OUT_OF_SIGHT := 64.0
const TRY_AGAIN := 0.25
const DRIP_DROPLETS := 2
const TORN_GIBS := 10
const TORN_DROPLETS := 40
const SHOT_RADIUS := 6.0
## What a piece blown off it drops.
const PIECE_LOOT := "nest"
## The first time it comes.
const HUNTED := "YOU ARE BEING HUNTED"

var scorpion: Scorpion
var _raid: RaidLevel
var _wait: float = 0.0


func _init(raid: RaidLevel, rng_seed: int) -> void:
	_raid = raid
	scorpion = Scorpion.new(
		GameData.scorpion(),
		raid.swarm,
		raid.grid,
		raid.fields.ground,
		rng_seed,
	)
	raid.swarm.guard = scorpion.through
	scorpion.ground.router = func(from: Vector2, to: Vector2) -> Vector2:
		return raid.pointers.guide.way(from, to).ahead


## Its view goes under the player, the marks over them.
func add_views() -> void:
	var view := ScorpionView.new()
	view.name = "Scorpion"
	view.scorpion = scorpion
	_raid.add_child(view)
	_raid.move_child(view, _raid.player.get_index())
	var marks := ScorpionMarks.new()
	marks.name = "ScorpionMarks"
	marks.scorpion = scorpion
	marks.texture_of = _raid.swarm_view().texture_of
	_raid.add_child(marks)
	_raid.move_child(marks, _raid.player.get_index() + 1)
	_raid.swarm_view().hide_type(_raid.type_of(Scorpion.ID))


## Starts a hunt now, the first or the next: the roar, then it comes in. False if one is
## on already.
func call_in() -> bool:
	if scorpion.body != null or scorpion.coming:
		return false
	_tell_of_player(0.0)
	scorpion.announce()
	return true


## Into the level, out of sight. False if there is no way in yet.
func _bring_in() -> bool:
	var at: Vector2 = _spot(true)
	var i: int = -1
	if at != Vector2.INF:
		i = _raid.swarm.spawn(at, _raid.type_of(Scorpion.ID), true)
	if i < 0:
		return false
	scorpion.join(i)
	_raid.swarm.reindex()
	return true


## Before the swarm moves.
func step(delta: float) -> void:
	if not scorpion.is_here() and scorpion.flung.is_empty():
		return
	_bring_back(delta)
	_tell_of_player(delta)
	scorpion.step(delta)
	_do_to_player()
	_do_to_raid()
	_spill()
	_see_it_off()


## After the swarm moved, before its dead are cleared.
func after_swarm() -> void:
	scorpion.on_deaths()
	if scorpion.died:
		_raid.loot.drop_part(scorpion.def.core_drop, scorpion.fell_at)
	for k: int in scorpion.cues.size():
		CueBus.play(scorpion.cues[k], scorpion.cue_spots[k])
	if scorpion.freeze > 0.0 or scorpion.shake > 0.0:
		_raid.jolt(scorpion.freeze, scorpion.shake)
	scorpion.clear_events()


## Roars once it is due back, and comes in once it has roared.
func _bring_back(delta: float) -> void:
	_wait -= delta
	if scorpion.coming:
		if scorpion.arrives_in <= 0.0 and _wait <= 0.0:
			_wait = TRY_AGAIN
			_bring_in()
		return
	if scorpion.away == null:
		return
	if _raid.run.threat.locked:
		scorpion.hurry()
	if scorpion.back_in <= 0.0:
		call_in()


## Off screen: the shortest walk of a few, or the longest.
func _spot(near: bool) -> Vector2:
	var best := Vector2.INF
	var best_far: float = INF if near else -INF
	for k: int in TRIES:
		var at: Vector2 = _raid.off_screen_spot()
		if at == Vector2.INF:
			continue
		var far: float = _raid.fields.ground.path_pixels(at)
		if (far < best_far) == near:
			best = at
			best_far = far
	return best


func _tell_of_player(delta: float) -> void:
	var player: RaidPlayer = _raid.player
	scorpion.prey.watch(player.position, player.shove, delta)
	scorpion.prey.dashing = player.state.is_dashing()
	scorpion.prey.spent = player.state.dashes <= 0


func _do_to_player() -> void:
	var player: RaidPlayer = _raid.player
	var prey: ScorpionPrey = scorpion.prey
	if player.state.is_dead():
		return
	if prey.dash_back:
		player.state.hasten_dash(1.0)
	if prey.thrown:
		player.shove = prey.throw
	if prey.push != Vector2.ZERO:
		var radius: float = player.state.def.radius
		player.position = GridMover.move_player(_raid.grid, player.position, prey.push, radius)
	_raid.hurt_player(prey.pain, CAUSE)


## Breaks the crates, fires the shots, and stops the swarm dead at its roar until it
## sets off. Threat does not fall while it hunts.
func _do_to_raid() -> void:
	for cell: Vector2i in scorpion.smashed:
		_raid.containers.damage(_raid.containers.index_at(cell), CRUSH_DAMAGE)
	for k: int in scorpion.shots.size():
		_raid.shots.fire(
			scorpion.shots[k],
			scorpion.shot_ways[k],
			scorpion.def.spray_speed,
			scorpion.def.spray_damage,
			SHOT_RADIUS,
		)
	if scorpion.screamed:
		_freeze()
		if scorpion.away == null:
			_raid.say_hunted(HUNTED)
	if scorpion.set_off:
		_let_go()
	if scorpion.left_now:
		scorpion.lair = _spot(false)
		if scorpion.lair == Vector2.INF:
			scorpion.lair = scorpion.body.at
	if scorpion.is_hunting():
		_raid.run.threat.stir()


## Its blood, and the loot in a piece that came off.
func _spill() -> void:
	var type: int = _raid.type_of(Scorpion.ID)
	for at: Vector2 in scorpion.drips:
		_raid.gore.burst(at, Vector2.ZERO, 0, type, DRIP_DROPLETS)
	for k: int in scorpion.torn.size():
		var at: Vector2 = scorpion.torn[k]
		_raid.loot.drop_part(scorpion.def.drop_of(scorpion.torn_pieces[k]), at)
		_raid.gore.burst(at, Vector2.ZERO, TORN_GIBS, type, TORN_DROPLETS)
		_raid.loot.drop_from(PIECE_LOOT, at, _raid.run.loot_quality(), _raid.run.loot_amount())


func _freeze() -> void:
	var swarm: SwarmSim = _raid.swarm
	for i: int in swarm.count:
		if swarm.awake[i] == 1 and scorpion.is_common(i):
			swarm.lead(i)
			swarm.drives[i] = Vector2.ZERO


func _let_go() -> void:
	for i: int in _raid.swarm.count:
		if scorpion.is_common(i):
			_raid.swarm.let_go(i)


## Out of sight, or as far as it means to run, it is out of the level.
func _see_it_off() -> void:
	var body: ScorpionBody = scorpion.body
	if body == null or body.state != ScorpionBody.State.LEAVE:
		return
	if not body.arrived and _raid.screen_rect().grow(OUT_OF_SIGHT).has_point(body.at):
		return
	var i: int = body.i
	scorpion.send_away()
	_raid.swarm.take_away(i)
	_raid.swarm.reindex()
