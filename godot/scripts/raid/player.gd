class_name RaidPlayer
extends Node2D
## The raid player: reads input-map actions, moves through the room grid,
## fires the weapon in hand (1, 2 and the wheel pick it), melees and dashes, and uses the
## kit: Q for a stim, G for a grenade thrown at the cursor.
## Stepped by the raid scene each physics tick so ordering is explicit.

signal health_changed(health: float, max_health: float)
## The name in each slot ("" for an empty one) and the slot in hand.
signal weapon_changed(names: PackedStringArray, active: int, ids: PackedStringArray)
signal died
## Each melee swing (hit or miss): containers in the arc take the punch.
signal meleed(origin: Vector2, facing: Vector2, hits: int)

const MUZZLE_OFFSET := 14.0
const HURT_FLASH_TIME := 0.12
const HURT_TINT := Color(2.5, 1.2, 1.2)
## How far to each side the two guns of a pair fire from.
const PAIR_OFFSET := 5.0
const RECOIL_RETURN := 25.0 ## Recoil eases back at this rate per second.
## A machine's shove fades at this rate per second.
const SHOVE_FADE := 8.0
const KICK := Color("ff8a1e")
## A charge this square to a wall stops dead; any less slides along it.
const HEAD_ON := 0.8
const CRASH_SHAKE := 0.6
const GUARD_BLINK_MSEC := 50
const GUARD_BLINK_ALPHA := 0.35

var state: PlayerState
var armament: Armament
var melee: MeleeAttack
## Stims and grenades; null in scenes without a kit (Q and G do nothing).
var kit: RaidKit
## Given the cause of a killing blow, the health to get up with (0 = none).
var last_chance: Callable
## Given a spot a charge ran into: breaks a crate there, and says if it did.
var breaks: Callable
## What guns do besides plain shots (null in the sandbox: only those fire).
var rig: GunRig
var aim := Vector2.RIGHT
var feel: FeelDef
## Set by the raid scene while the mouse is over a debug panel, so clicks there do not fire.
var mouse_blocked: bool = false

var _rng := RandomNumberGenerator.new()
var _hurt_flash: float = 0.0
var _mouse_screen := Vector2.INF
var _recoil: float = 0.0
var _wheel := WeaponWheel.new()
var _moving: bool = false
## A machine is throwing the player this way, in pixels a second.
var shove := Vector2.ZERO
## The way the player pushes and gets nowhere (ZERO when nothing stops them).
var pushing := Vector2.ZERO

@onready var _sprite: PlayerSprite = $Sprite
@onready var camera: RaidCamera = $Camera
@onready var slash: SlashView = $Slash


func setup(def: PlayerDef, spawn_at: Vector2, rng_seed: int) -> void:
	state = PlayerState.new(def)
	_wheel.still_seconds = def.wheel_still_seconds
	armament = Armament.new(
		GameData.weapon(def.primary_weapon),
		GameData.weapon(def.secondary_weapon) if not def.secondary_weapon.is_empty() else null,
	)
	armament.pair_rate = def.pair_rate
	melee = MeleeAttack.new(GameData.melee(def.melee))
	slash.def = melee.def
	_rng.seed = rng_seed
	respawn(spawn_at)


## Game-feel numbers for recoil and the camera (shared, tuned live).
func set_feel(feel_def: FeelDef) -> void:
	feel = feel_def
	camera.feel = feel_def


func respawn(at: Vector2) -> void:
	state.reset()
	armament.reset()
	shove = Vector2.ZERO
	position = at
	_emit_status()


func physics_tick(delta: float, grid: RoomGrid, swarm: SwarmSim, shots: ProjectileSim) -> void:
	var was_healing: bool = state.is_healing()
	state.tick(delta)
	if was_healing:
		health_changed.emit(state.health, state.max_health())
	armament.tick(delta)
	melee.tick(delta)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if state.is_dead():
		return
	_update_aim()
	_move(delta, grid, swarm)
	if kit != null:
		_use_kit(grid)
	_pick_weapon()
	_turn_wheel(delta)
	var firing: bool = not mouse_blocked and Input.is_action_pressed("fire")
	_hold_gun(delta, firing)
	if mouse_blocked:
		return
	if firing or armament.is_mid_volley():
		_fire(shots, grid, swarm)
	if Input.is_action_pressed("melee"):
		_melee(swarm)


## Applies damage; a swarm contact hit respects the contact guard. Returns
## what landed. `last_chance` may hand back health after a killing blow.
func take_hit(amount: float, contact: bool = false, cause: String = "") -> float:
	var taken: float = state.take_contact(amount) if contact else state.take_damage(amount)
	if taken <= 0.0:
		return 0.0
	if state.is_dead() and last_chance.is_valid():
		var spare: float = last_chance.call(cause)
		if spare > 0.0:
			state.revive(spare)
	_hurt_flash = HURT_FLASH_TIME
	health_changed.emit(state.health, state.max_health())
	if state.is_dead():
		CueBus.play(&"player_death", position)
		died.emit()
	else:
		CueBus.play(&"player_hurt", position)
	return taken


func _process(delta: float) -> void:
	rotation = aim.angle()
	camera.aim = aim
	_recoil = lerpf(_recoil, 0.0, minf(RECOIL_RETURN * delta, 1.0))
	_sprite.position = Vector2(-roundf(_recoil), 0.0)
	if state != null and state.is_staggered():
		_sprite.position.y = roundf(sin(Time.get_ticks_msec() * 0.05) * 2.0)
	if armament != null:
		_sprite.hold(armament.in_hands())
	_sprite.show_motion(_moving, state != null and state.is_dashing(), delta)
	_sprite.modulate = HURT_TINT if _hurt_flash > 0.0 else Color.WHITE
	if state != null and state.is_guarded():
		_sprite.modulate.a = guard_blink_alpha(Time.get_ticks_msec())
	_sprite.visible = not state.is_dead() if state != null else true


## Sprite alpha while the contact guard is up: a fast blink (the guard's cue).
static func guard_blink_alpha(msec: int) -> float:
	return GUARD_BLINK_ALPHA if (msec / GUARD_BLINK_MSEC) % 2 == 0 else 1.0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_screen = (event as InputEventMouseMotion).position
	elif mouse_blocked:
		return
	elif event.is_action_pressed("weapon_next"):
		_wheel.turn(1)
	elif event.is_action_pressed("weapon_prev"):
		_wheel.turn(-1)


## Aims at the last mouse position, re-projected each tick so the aim follows
## the world as the camera moves even when the mouse is still.
func _update_aim() -> void:
	if _mouse_screen == Vector2.INF:
		return
	var mouse_world: Vector2 = get_canvas_transform().affine_inverse() * _mouse_screen
	var to_mouse: Vector2 = mouse_world - global_position
	if to_mouse.length_squared() > 4.0:
		aim = to_mouse.normalized()


func _move(delta: float, grid: RoomGrid, swarm: SwarmSim) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dash"):
		if state.try_dash(input if input != Vector2.ZERO else aim):
			CueBus.play(&"dash", position, state.dash_direction)
			_kick_back(swarm)
	elif Input.is_action_pressed("dash") and state.hold_charge(input, delta):
		CueBus.play(&"barrel_charge", position, state.dash_direction)
	_moving = input != Vector2.ZERO
	_step(grid, state.velocity(input) * delta)
	if state.is_charging() and pushing.dot(state.dash_direction) > HEAD_ON:
		_run_into(grid)
	if shove != Vector2.ZERO:
		position = GridMover.move_player(grid, position, shove * delta, state.def.radius)
		shove = shove.move_toward(Vector2.ZERO, 8.0) * exp(-SHOVE_FADE * delta)


## A charge met something square on: a crate breaks and it goes on, a wall stops it. The
## edge of a gap does neither.
func _run_into(grid: RoomGrid) -> void:
	var radius: float = state.def.radius
	var wall: bool = false
	for side: float in [0.0, -0.8, 0.8]:
		var at: Vector2 = position + pushing * (radius + 6.0) + pushing.orthogonal() * radius * side
		if breaks.is_valid() and breaks.call(at):
			return
		wall = wall or grid.is_solid_at(at)
	if not wall:
		return
	CueBus.play(&"barrel_crash", position, state.dash_direction)
	camera.shake.add(CRASH_SHAKE)
	state.crash()


## Moves by `motion`, slipping round a corner that is barely in the way.
func _step(grid: RoomGrid, motion: Vector2) -> void:
	var radius: float = state.def.radius
	var to: Vector2 = GridMover.move_player(grid, position, motion, radius)
	pushing = GridMover.stopped_way(position, to, motion)
	if pushing != Vector2.ZERO:
		var round: Vector2 = GridMover.round_corner(grid, to, motion, radius)
		if round != to:
			pushing = Vector2.ZERO
			to = round
	position = to


## The Kickback mod: a dash shoves what is near the player away.
func _kick_back(swarm: SwarmSim) -> void:
	var reach: float = 0.0
	for gun: WeaponDef in armament.in_hands():
		reach = maxf(reach, gun.dash_shove)
	if reach <= 0.0 or rig == null:
		return
	Blasts.shove(swarm, position, reach)
	rig.fx.ring(position, reach, KICK)
	CueBus.play(&"kickback", position)


## 1 and 2: the weapon in that slot; an empty slot denies.
func _pick_weapon() -> void:
	for slot: int in Armament.SLOTS:
		if not Input.is_action_just_pressed("weapon_%d" % (slot + 1)) or slot == armament.active:
			continue
		var swapped: bool = armament.select(slot)
		CueBus.play(&"weapon_swap" if swapped else &"kit_deny", position)
		_emit_weapon()


## The wheel goes round the weapons carried; with only one it does nothing.
func _turn_wheel(delta: float) -> void:
	var step: int = _wheel.tick(delta)
	if step != 0 and armament.select(armament.slot_along(step)):
		CueBus.play(&"weapon_swap", position)
		_emit_weapon()


## Winds up, charges and feeds the gun in hand, whether or not it fires.
func _hold_gun(delta: float, firing: bool) -> void:
	if rig != null:
		var least: int = 1
		rig.hunger = 1.0
		for gun: WeaponDef in armament.in_hands():
			least = maxi(least, gun.fed_floor)
			rig.hunger = minf(rig.hunger, gun.hunger_scale)
		armament.stage = maxi(rig.fed.stage(), least)
	armament.hold(delta, firing)
	state.gun_scale = armament.move_scale(firing)
	if armament.just_started:
		armament.just_started = false
		var winding: bool = armament.current().spin_seconds > 0.0
		CueBus.play(&"minigun_spin" if winding else &"rail_charge", position)


func _fire(shots: ProjectileSim, grid: RoomGrid, swarm: SwarmSim) -> void:
	var weapon: WeaponDef = armament.try_fire()
	if weapon == null:
		return
	var muzzle: Vector2 = position + aim * MUZZLE_OFFSET
	if armament.off_hand_in(armament.active) != null:
		muzzle += aim.orthogonal() * PAIR_OFFSET * (1.0 if armament.last_hand == 0 else -1.0)
	if weapon != armament.last_fired:
		CueBus.play(&"crit_shot", muzzle)
	if weapon.mode == "shots":
		_shoot(weapon, muzzle, shots)
	elif rig != null:
		rig.fire(weapon, muzzle, aim, aim_target(weapon.max_range), grid, swarm)
		drink(rig.take_health())
	CueBus.play(StringName(weapon.fire_cue), muzzle, aim)
	camera.shot(aim, weapon.punch)
	if feel != null:
		_recoil = feel.recoil_pixels * weapon.punch


func _shoot(weapon: WeaponDef, muzzle: Vector2, shots: ProjectileSim) -> void:
	for k: int in weapon.pellets:
		var spread: float = deg_to_rad(_rng.randf_range(-0.5, 0.5) * weapon.spread_degrees)
		var fired: bool = shots.fire(muzzle, aim.rotated(spread), weapon, weapon.shot_style())
		if fired and weapon.range_min > 0.0:
			shots.set_last_range(_rng.randf_range(weapon.range_min, weapon.max_range))


## Health a gun or an implant gives back.
func drink(amount: float) -> void:
	if amount > 0.0 and not state.is_full_health():
		state.heal(amount)
		health_changed.emit(state.health, state.max_health())


## Where the cursor is in the world; with no mouse yet, range ahead along the aim.
func aim_target(reach: float) -> Vector2:
	if _mouse_screen == Vector2.INF:
		return position + aim * reach
	return get_canvas_transform().affine_inverse() * _mouse_screen


## Q uses a stim, G throws a grenade; a refusal plays the deny cue.
func _use_kit(grid: RoomGrid) -> void:
	if Input.is_action_just_pressed("stim"):
		var used: bool = kit.use_stim(state)
		CueBus.play(&"stim_use" if used else &"kit_deny", position)
	if Input.is_action_just_pressed("grenade"):
		var target: Vector2 = aim_target(kit.def.grenade_range)
		if kit.throw_grenade(position, target, grid):
			CueBus.play(&"grenade_throw", position, aim)
		else:
			CueBus.play(&"kit_deny", position)


func _melee(swarm: SwarmSim) -> void:
	var hits: int = melee.swing(swarm, position, aim)
	if hits < 0:
		return
	meleed.emit(position, aim, hits)
	slash.reach_scale = melee.reach_scale
	slash.swing(aim)
	CueBus.play(&"melee_swing", position, aim)
	if hits > 0:
		CueBus.play(&"melee_hit", position + aim * melee.reach() * 0.5, aim)


## The slash meets enemy bullets: each one cut bursts. Returns where they were.
func cut_bullets(shots: EnemyShotSim) -> PackedVector2Array:
	var gone: PackedVector2Array = melee.cut(shots, position)
	for at: Vector2 in gone:
		CueBus.play(&"shot_cut", at, position.direction_to(at))
	return gone


## Re-sends health and weapon status (after the weapon is swapped).
func refresh_status() -> void:
	_emit_status()


func _emit_status() -> void:
	health_changed.emit(state.health, state.max_health())
	_emit_weapon()


func _emit_weapon() -> void:
	var names := PackedStringArray()
	var ids := PackedStringArray()
	for slot: int in Armament.SLOTS:
		var weapon: WeaponDef = armament.weapon_in(slot)
		var pair: String = " x2" if armament.off_hand_in(slot) != null else ""
		names.append(weapon.display_name + pair if weapon != null else "")
		ids.append(weapon.id if weapon != null else "")
	weapon_changed.emit(names, armament.active, ids)
