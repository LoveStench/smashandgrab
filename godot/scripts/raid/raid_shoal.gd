class_name RaidShoal
extends RefCounted
## The raid's side of Her and the Shoal (Stage 16): brings them in from off
## screen, tells them about the player, and carries out what they do to the
## player, the crates, the camera and the speakers. F10 calls her (dev only).

## The cause of death and hurt the run log and the gear see.
const CAUSE := "her"
## Spots looked at for each arrival; the nearest to walk from is taken.
const TRIES := 6
const CRUSH_DAMAGE := 99999.0

var shoal: Shoal
var _raid: RaidLevel
var _refill: float = 0.0


func _init(raid: RaidLevel, rng_seed: int) -> void:
	_raid = raid
	shoal = Shoal.new(GameData.shoal(), raid.swarm, raid.grid, raid.fields.ground, rng_seed)
	raid.swarm.guard = shoal.through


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


## Sends the ordinary swarm off and brings Her in. False if there is no way in.
func call_her() -> bool:
	if shoal.holds_the_horde():
		return false
	var at: Vector2 = _way_in()
	if at == Vector2.INF:
		return false
	for i: int in range(_raid.swarm.count - 1, -1, -1):
		if not _raid.swarm.def_of(i).is_anchored():
			_raid.swarm.take_away(i)
	_raid.swarm.reindex()
	shoal.refresh()
	_bring(Shoal.HER, at)
	shoal.say(&"her_comes", _raid.player.position)
	return true


## Before the swarm moves.
func step(delta: float) -> void:
	if not shoal.is_here():
		return
	_send_more(delta)
	_tell_of_player(delta)
	shoal.step(delta)
	_do_to_player()
	_break_crates()


## After the swarm moved, before its dead are cleared.
func after_swarm() -> void:
	if not shoal.is_here():
		return
	shoal.on_deaths()
	if shoal.her == null:
		_raid.player.gripped = false
		if shoal.scatter <= 0.0:
			_slip_away()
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
	if shoal.her == null or _refill > 0.0:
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


## What is left of the pack goes once it is off the screen.
func _slip_away() -> void:
	var seen: Rect2 = _raid.screen_rect().grow(32.0)
	var gone: bool = false
	for i: int in range(_raid.swarm.count - 1, -1, -1):
		if _raid.swarm.def_of(i).is_driven() and not seen.has_point(_raid.swarm.positions[i]):
			_raid.swarm.take_away(i)
			gone = true
	if gone:
		_raid.swarm.reindex()
		shoal.refresh()
