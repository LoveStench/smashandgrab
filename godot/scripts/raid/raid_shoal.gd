class_name RaidShoal
extends RefCounted
## The raid's side of Her and the Shoal (Stage 16): brings them in from off
## screen, lays their feasts, tells them about the player, and carries out what they
## do to the player, the swarm, the crates, the camera and the speakers. F10 lays the
## first feast (dev only).

## The cause of death and hurt the run log and the gear see.
const CAUSE := "her"
## Spots looked at for each arrival; the nearest to walk from is taken.
const TRIES := 6
const CRUSH_DAMAGE := 99999.0
## The creatures a feast draws and her scream scares; the rest stay.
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
const EATEN_DROPLETS := 6
## A den: guesses, how far off at most, and how open it must be.
const DEN_TRIES := 160
const DEN_FAR := 2600.0
## The next one is no nearer than this, if there is a choice.
const DEN_NEAR := 1000.0
const DEN_WAYS := 12
const DEN_OPEN := 190.0
const DEN_ROOM := 105.0

var shoal: Shoal
var _raid: RaidLevel
var _refill: float = 0.0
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


## F10: lays a feast in the nearest big room, or ends the wait for one under way.
## False if there is nowhere for it, or she is hunting already.
func call_her() -> bool:
	if shoal.feast.is_on():
		shoal.feast.disturbed = true
		return true
	if shoal.is_here():
		return false
	return _lay_feast()


## Before the swarm moves.
func step(delta: float) -> void:
	if not shoal.is_here() and not shoal.wants_her:
		return
	shoal.relentless = _raid.run.threat.locked
	_bring_her(delta)
	_send_more(delta)
	_tell_of_player(delta)
	shoal.step(delta)
	_do_to_player()
	_break_crates()
	_clear_up()
	if shoal.holds_the_horde():
		_raid.run.threat.stir()
		_slip_off(_sent_away)


## After the swarm moved, before its dead are cleared.
func after_swarm() -> void:
	if not shoal.is_here():
		return
	shoal.on_deaths()
	if shoal.her == null:
		_raid.player.gripped = false
	if shoal.scatter <= 0.0:
		_slip_off(_gang_leaving)
	for k: int in shoal.cues.size():
		CueBus.play(shoal.cues[k], shoal.cue_spots[k])
	_raid.jolt(shoal.freeze, shoal.shake)
	shoal.clear_events()


## The player slashed.
func slashed(aim: Vector2, half_arc: float) -> void:
	shoal.prey.at = _raid.player.position
	shoal.slashed(aim, half_arc)


## In her mouth nothing else can hurt them.
func shields_from(cause: String) -> bool:
	return shoal.prey.gripped and cause != CAUSE


func _send_more(delta: float) -> void:
	_refill -= delta
	if shoal.her == null or not shoal.her.is_after_you() or _refill > 0.0:
		return
	_refill = shoal.def.refill_seconds
	var kind: String = shoal.pack.wanted(shoal.def.pack_size)
	var at: Vector2 = _way_in() if not kind.is_empty() else Vector2.INF
	if at != Vector2.INF:
		_bring(kind, at)


func _bring(kind: String, at: Vector2) -> void:
	var i: int = _raid.swarm.spawn(at, _raid.type_of(kind), true)
	if i >= 0:
		shoal.join(i, kind)
		_raid.swarm.reindex()


## Off screen, and the shortest walk of a few.
func _way_in() -> Vector2:
	var best := Vector2.INF
	var best_far: float = INF
	for k: int in TRIES:
		var at: Vector2 = _raid.off_screen_spot()
		if at == Vector2.INF:
			continue
		var far: float = _raid.fields.ground.path_pixels(at)
		if far < best_far:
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
	player.state.drag_scale = prey.drag if shoal.her != null else 1.0
	if prey.dash_stopped:
		player.state.stop_dash()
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


## She comes to a feast a little after it begins, and at once if it is broken up
## without her or never found.
func _bring_her(delta: float) -> void:
	var feast: ShoalFeast = shoal.feast
	if feast.phase == ShoalFeast.Phase.SET and shoal.her == null and not shoal.relentless:
		if feast.seconds > shoal.def.patience_seconds:
			feast.disturbed = true
	var due: bool = (
		feast.phase == ShoalFeast.Phase.HERD and feast.seconds > shoal.def.come_seconds
	)
	_wait -= delta
	if shoal.her != null or _wait > 0.0 or not (due or shoal.wants_her):
		return
	_wait = TRY_AGAIN
	var at: Vector2 = _way_in()
	if at == Vector2.INF:
		return
	_bring(Shoal.HER, at)
	if shoal.her == null:
		return
	shoal.her.at = at
	if shoal.wants_her:
		shoal.wants_her = false
		shoal.her.scream(shoal)
	else:
		shoal.her.come(shoal)


## What the step asked for: the swarm called to the feast or scared off, the eaten
## gone, her blood on the floor, and the next feast once she turns to go.
func _clear_up() -> void:
	if shoal.feast.began:
		_call_to_feast()
	if shoal.screamed:
		_scare(1)
	if shoal.left_now:
		_scare(0)
		_raid.director.waves_called = 1
		if not shoal.feast.is_on():
			_lay_feast()
	for at: Vector2 in shoal.drips:
		_raid.gore.burst(at, Vector2.ZERO, 0, _raid.type_of(Shoal.HER), DRIP_DROPLETS)
	_take_eaten()
	_see_her_off()


func _take_eaten() -> void:
	if shoal.eaten.is_empty():
		return
	for i: int in range(_raid.swarm.count - 1, -1, -1):
		if shoal.eaten.has(_raid.swarm.ids[i]):
			var type: int = _raid.swarm.types[i]
			_raid.gore.burst(_raid.swarm.positions[i], Vector2.ZERO, 1, type, EATEN_DROPLETS)
			_raid.swarm.take_away(i)
	_raid.swarm.reindex()
	shoal.refresh()


## She has reached the next feast: she eats if it is under way, and is out of the
## level until it is if you cannot see her.
func _see_her_off() -> void:
	var her: ShoalHer = shoal.her
	if her == null or her.state != ShoalHer.State.LEAVE or not her.arrived:
		return
	if shoal.feast.phase == ShoalFeast.Phase.HERD:
		her.come(shoal)
	elif not _raid.screen_rect().grow(OUT_OF_SIGHT).has_point(her.at):
		var i: int = her.body.i
		shoal.send_away()
		_raid.swarm.take_away(i)
		_raid.swarm.reindex()
		shoal.refresh()


## The swarm you were fighting runs to the light too, if it can see it; the rest go.
func _call_to_feast() -> void:
	var swarm: SwarmSim = _raid.swarm
	var feast: ShoalFeast = shoal.feast
	for i: int in swarm.count:
		if swarm.awake[i] == 0 or not _sent_away(i) or swarm.is_led(i):
			continue
		if feast.herd.size() < shoal.def.feast_most and shoal.ground.open(
				swarm.positions[i],
				feast.den,
			):
			feast.take(swarm, i)
		else:
			swarm.fleeing[i] = 1


## The swarm on its feet runs from you (1), or turns back (0).
func _scare(flee: int) -> void:
	for i: int in _raid.swarm.count:
		if _raid.swarm.awake[i] == 1 and not _raid.swarm.is_led(i) and _is_common(i):
			_raid.swarm.fleeing[i] = flee


func _is_common(i: int) -> bool:
	return COMMON.has(_raid.swarm.def_of(i).id.trim_prefix(EnemyDef.elite_id("")))


## The ordinary swarm on the run. What sleeps, and what has a name, stays.
func _sent_away(i: int) -> bool:
	return _raid.swarm.awake[i] == 1 and _is_common(i) and not _raid.swarm.is_led(i)


func _gang_leaving(i: int) -> bool:
	var body: ShoalBody = shoal.body_of(i)
	return body != null and body.leaving


## Takes those who are `going` out of the level once they are off the screen.
func _slip_off(going: Callable) -> void:
	var seen: Rect2 = _raid.screen_rect().grow(OUT_OF_SIGHT)
	var gone: bool = false
	for i: int in range(_raid.swarm.count - 1, -1, -1):
		if not seen.has_point(_raid.swarm.positions[i]) and going.call(i):
			_raid.swarm.take_away(i)
			gone = true
	if gone:
		_raid.swarm.reindex()
		shoal.refresh()


## Puts the gang and sleeping swarm in a big room off screen. If there is no other,
## the last one will do again.
func _lay_feast() -> bool:
	var den: Vector2 = _pick_den()
	if den == Vector2.INF:
		den = shoal.feast.den
	if den == Vector2.ZERO:
		return false
	shoal.feast.lay(den)
	for k: int in ShoalFeast.GANG.size():
		var turn: float = TAU * k / ShoalFeast.GANG.size()
		_bring(ShoalFeast.GANG[k], shoal.ground.slot(den, turn, ShoalFeast.SEAT))
	for k: int in shoal.def.feast_swarm:
		var turn: float = shoal.rng.randf() * TAU
		var at: Vector2 = shoal.ground.slot(den, turn, shoal.rng.randf_range(40.0, 190.0))
		var i: int = _raid.swarm.spawn(at, _raid.type_of("swarmer"), false)
		if i >= 0:
			shoal.feast.take(_raid.swarm, i)
	_raid.swarm.reindex()
	return true


## The middle of the nearest roomy place you cannot see, by a few dozen guesses.
func _pick_den() -> Vector2:
	var best := Vector2.INF
	var best_score: float = -INF
	var seen: Rect2 = _raid.screen_rect().grow(OUT_OF_SIGHT)
	for k: int in DEN_TRIES:
		var cell := Vector2i(
			shoal.rng.randi_range(0, _raid.grid.width - 1),
			shoal.rng.randi_range(0, _raid.grid.height - 1),
		)
		var at: Vector2 = RoomGrid.cell_center(cell)
		if _raid.grid.blocks(cell, true) or seen.has_point(at):
			continue
		if at.distance_to(_raid.player.position) > DEN_FAR:
			continue
		var room: float = _room_round(at)
		if room < DEN_ROOM:
			continue
		var walk: float = _raid.pointers.guide.way(at, _raid.player.position).walk
		var score: float = room * 4.0 - walk * 0.25
		if shoal.feast.den != Vector2.ZERO:
			score -= maxf(DEN_NEAR - walk, 0.0)
		if walk < DEN_FAR and score > best_score:
			best = at
			best_score = score
	return best


## How far it is open round `at`, on average.
func _room_round(at: Vector2) -> float:
	var sum: float = 0.0
	for k: int in DEN_WAYS:
		sum += shoal.ground.reach(at, TAU * k / DEN_WAYS, DEN_OPEN)
	return sum / DEN_WAYS
