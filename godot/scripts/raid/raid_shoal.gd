class_name RaidShoal
extends RefCounted
## The raid's side of Her (Stage 16): brings her in from off screen and back again
## after she is pushed off, tells her about the player, and carries out what she does
## to the player, the swarm, the crates, the camera and the speakers. F10 calls her
## (dev only).

## The cause of death and hurt the run log and the gear see.
const CAUSE := "her"
## Spots looked at for each arrival and each way out.
const TRIES := 6
const CRUSH_DAMAGE := 99999.0
## The creatures that freeze at her scream, die under her and run; the rest stay.
const COMMON: Array[String] = [
	"swarmer",
	"spitter",
	"drifter",
	"brute",
	"bloater",
	"lasso",
	"howler",
]
const OUT_OF_SIGHT := 64.0
const TRY_AGAIN := 0.25
const DRIP_DROPLETS := 2
const TRAMPLE := 44.0
const TRAMPLED_GIBS := 4
const TRAMPLED_DROPLETS := 10

var shoal: Shoal
var _raid: RaidLevel
var _wait: float = 0.0


func _init(raid: RaidLevel, rng_seed: int) -> void:
	_raid = raid
	shoal = Shoal.new(GameData.shoal(), raid.swarm, raid.grid, raid.fields.ground, rng_seed)
	raid.swarm.guard = shoal.through
	shoal.ground.router = func(from: Vector2, to: Vector2) -> Vector2:
		return raid.pointers.guide.way(from, to).ahead


## Her view goes under the player, the marks over them.
func add_views() -> void:
	var view := ShoalView.new()
	view.name = "Shoal"
	view.shoal = shoal
	_raid.add_child(view)
	_raid.move_child(view, _raid.player.get_index())
	var marks := ShoalMarks.new()
	marks.name = "ShoalMarks"
	marks.shoal = shoal
	marks.player = _raid.player
	_raid.add_child(marks)
	_raid.move_child(marks, _raid.player.get_index() + 1)
	_raid.swarm_view().hide_type(_raid.type_of(Shoal.HER))


## Brings her in now, for the first time or back again. False if she is here
## already or there is no way in.
func call_her() -> bool:
	if shoal.her != null:
		return false
	var at: Vector2 = _spot(true)
	var i: int = -1
	if at != Vector2.INF:
		i = _raid.swarm.spawn(at, _raid.type_of(Shoal.HER), true)
	if i < 0:
		return false
	shoal.join(i)
	_raid.swarm.reindex()
	return true


## Before the swarm moves.
func step(delta: float) -> void:
	if not shoal.is_here():
		return
	_bring_back(delta)
	_tell_of_player(delta)
	shoal.step(delta)
	_do_to_player()
	_break_crates()
	_do_to_swarm()
	for at: Vector2 in shoal.drips:
		_raid.gore.burst(at, Vector2.ZERO, 0, _raid.type_of(Shoal.HER), DRIP_DROPLETS)
	_see_her_off()


## After the swarm moved, before its dead are cleared.
func after_swarm() -> void:
	if not shoal.is_here():
		return
	shoal.on_deaths()
	if shoal.her == null:
		_raid.player.gripped = false
	if shoal.died:
		_turn_back()
	for k: int in shoal.cues.size():
		CueBus.play(shoal.cues[k], shoal.cue_spots[k])
	_raid.jolt(shoal.freeze, shoal.shake)
	shoal.clear_events()


## In her mouth nothing else can hurt them.
func shields_from(cause: String) -> bool:
	return shoal.prey.gripped and cause != CAUSE


func _bring_back(delta: float) -> void:
	if shoal.away == null:
		return
	if _raid.run.threat.locked:
		shoal.hurry()
	_wait -= delta
	if shoal.back_in <= 0.0 and _wait <= 0.0:
		_wait = TRY_AGAIN
		call_her()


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
	var prey: ShoalPrey = shoal.prey
	prey.watch(player.position, player.shove, delta)
	prey.dashing = player.state.is_dashing()
	prey.dash_way = player.state.dash_direction
	prey.spent = player.state.dashes <= 0
	prey.firing = Input.is_action_pressed("fire") and not player.mouse_blocked
	prey.health = player.state.health
	prey.max_health = player.state.max_health()


func _do_to_player() -> void:
	var player: RaidPlayer = _raid.player
	var prey: ShoalPrey = shoal.prey
	if player.state.is_dead():
		return
	player.gripped = prey.gripped
	if prey.dash_back:
		player.state.hasten_dash(1.0)
	if prey.thrown:
		player.shove = prey.throw
	var push: Vector2 = prey.push
	if prey.gripped and shoal.her.state == ShoalHer.State.HAS:
		player.shove = Vector2.ZERO
		push = prey.mouth - player.position if prey.mouth != Vector2.ZERO else Vector2.ZERO
	if push != Vector2.ZERO:
		var radius: float = player.state.def.radius
		player.position = GridMover.move_player(_raid.grid, player.position, push, radius)
	_raid.hurt_player(prey.pain, CAUSE)


func _break_crates() -> void:
	for cell: Vector2i in shoal.smashed:
		_raid.containers.damage(_raid.containers.index_at(cell), CRUSH_DAMAGE)


## At her scream the swarm stops dead and looks her way; she comes through it; then
## what is left runs, until she turns to go. Threat does not fall while she hunts.
func _do_to_swarm() -> void:
	if shoal.screamed:
		_freeze()
	if shoal.broke_in:
		_scatter()
	if shoal.left_now:
		_turn_back()
		_raid.director.waves_called = 1
		shoal.lair = _spot(false)
		if shoal.lair == Vector2.INF:
			shoal.lair = shoal.her.at
	if shoal.is_hunting():
		_raid.run.threat.stir()
		_trample()
		_slip_off()


func _freeze() -> void:
	var swarm: SwarmSim = _raid.swarm
	for i: int in swarm.count:
		if swarm.awake[i] == 1 and _is_common(i):
			swarm.lead(i)
			swarm.drives[i] = Vector2.ZERO
			swarm.facings[i] = swarm.positions[i].angle_to_point(shoal.her.at)


func _scatter() -> void:
	for i: int in _raid.swarm.count:
		if _raid.swarm.awake[i] == 1 and _is_common(i):
			_raid.swarm.let_go(i)
			_raid.swarm.fleeing[i] = 1


func _turn_back() -> void:
	for i: int in _raid.swarm.count:
		if _raid.swarm.awake[i] == 1 and _is_common(i):
			_raid.swarm.let_go(i)
			_raid.swarm.fleeing[i] = 0


## Whatever she runs into is gone. Not the player's kills: no threat and no loot.
func _trample() -> void:
	var swarm: SwarmSim = _raid.swarm
	var her: ShoalHer = shoal.her
	var hit: bool = false
	for i: int in range(swarm.count - 1, -1, -1):
		var at: Vector2 = swarm.positions[i]
		if at.distance_squared_to(her.at) > TRAMPLE * TRAMPLE or not _is_common(i):
			continue
		var way := Vector2.from_angle(her.facing)
		_raid.gore.burst(at, way, TRAMPLED_GIBS, swarm.types[i], TRAMPLED_DROPLETS)
		shoal.say(&"her_eats", at)
		shoal.jolt(0.0, 0.25)
		swarm.take_away(i)
		hit = true
	if hit:
		swarm.reindex()
		shoal.refresh()


func _is_common(i: int) -> bool:
	return COMMON.has(_raid.swarm.def_of(i).id.trim_prefix(EnemyDef.elite_id("")))


## Takes the swarm on the run out of the level once it is off the screen.
func _slip_off() -> void:
	var swarm: SwarmSim = _raid.swarm
	var seen: Rect2 = _raid.screen_rect().grow(OUT_OF_SIGHT)
	var gone: bool = false
	for i: int in range(swarm.count - 1, -1, -1):
		if swarm.fleeing[i] == 1 and _is_common(i) and not seen.has_point(swarm.positions[i]):
			swarm.take_away(i)
			gone = true
	if gone:
		swarm.reindex()
		shoal.refresh()


## Out of sight, or as far as she means to run, she is out of the level.
func _see_her_off() -> void:
	var her: ShoalHer = shoal.her
	if her == null or her.state != ShoalHer.State.LEAVE:
		return
	if not her.arrived and _raid.screen_rect().grow(OUT_OF_SIGHT).has_point(her.at):
		return
	var i: int = her.i
	shoal.send_away()
	_raid.swarm.take_away(i)
	_raid.swarm.reindex()
