class_name RaidPlayer
extends Node2D
## The raid player: reads input-map actions, moves through the room grid,
## fires the weapon in hand (1, 2 and the wheel pick it), melees and dashes, and uses the
## kit: Q for a stim, G for a grenade thrown at the cursor.
## Stepped by the raid scene each physics tick so ordering is explicit.

signal health_changed(health: float, max_health: float)
## The name in each slot ("" for an empty one) and the slot in hand.
signal weapon_changed(names: PackedStringArray, active: int)
signal died
## Each melee swing (hit or miss): containers in the arc take the punch.
signal meleed(origin: Vector2, facing: Vector2)

const MUZZLE_OFFSET := 14.0
const HURT_FLASH_TIME := 0.12
const HURT_TINT := Color(2.5, 1.2, 1.2)
const RECOIL_RETURN := 25.0 ## Recoil eases back at this rate per second.
const GUARD_BLINK_MSEC := 50
const GUARD_BLINK_ALPHA := 0.35

var state: PlayerState
var armament: Armament
var melee: MeleeAttack
## Stims and grenades; null in scenes without a kit (Q and G do nothing).
var kit: RaidKit
var aim := Vector2.RIGHT
var feel: FeelDef
## Set by the raid scene while the mouse is over a debug panel, so clicks there do not fire.
var mouse_blocked: bool = false

var _rng := RandomNumberGenerator.new()
var _hurt_flash: float = 0.0
var _mouse_screen := Vector2.INF
var _recoil: float = 0.0
var _wheel := WeaponWheel.new()

@onready var _sprite: Sprite2D = $Sprite
@onready var camera: RaidCamera = $Camera


func setup(def: PlayerDef, spawn_at: Vector2, rng_seed: int) -> void:
	state = PlayerState.new(def)
	_wheel.still_seconds = def.wheel_still_seconds
	armament = Armament.new(
		GameData.weapon(def.primary_weapon),
		GameData.weapon(def.secondary_weapon) if not def.secondary_weapon.is_empty() else null,
	)
	melee = MeleeAttack.new(GameData.melee(def.melee))
	_rng.seed = rng_seed
	respawn(spawn_at)


## Game-feel numbers for recoil and the camera (shared, tuned live).
func set_feel(feel_def: FeelDef) -> void:
	feel = feel_def
	camera.feel = feel_def


func respawn(at: Vector2) -> void:
	state.reset()
	armament.reset()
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
	_move(delta, grid)
	if kit != null:
		_use_kit(grid)
	_pick_weapon()
	_turn_wheel(delta)
	if mouse_blocked:
		return
	if Input.is_action_pressed("fire") or armament.is_mid_volley():
		_fire(shots)
	if Input.is_action_pressed("melee"):
		_melee(swarm)


## Applies damage; a swarm contact hit respects the contact guard.
func take_hit(amount: float, contact: bool = false) -> void:
	var taken: float = state.take_contact(amount) if contact else state.take_damage(amount)
	if taken <= 0.0:
		return
	_hurt_flash = HURT_FLASH_TIME
	health_changed.emit(state.health, state.max_health())
	if state.is_dead():
		CueBus.play(&"player_death", position)
		died.emit()
	else:
		CueBus.play(&"player_hurt", position)


func _process(delta: float) -> void:
	rotation = aim.angle()
	camera.aim = aim
	_recoil = lerpf(_recoil, 0.0, minf(RECOIL_RETURN * delta, 1.0))
	_sprite.position = Vector2(-roundf(_recoil), 0.0)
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


func _move(delta: float, grid: RoomGrid) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dash"):
		if state.try_dash(input if input != Vector2.ZERO else aim):
			CueBus.play(&"dash", position, state.dash_direction)
	position = GridMover.move_player(
		grid,
		position,
		state.velocity(input) * delta,
		state.def.radius,
	)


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


func _fire(shots: ProjectileSim) -> void:
	var weapon: WeaponDef = armament.try_fire()
	if weapon == null:
		return
	var muzzle: Vector2 = position + aim * MUZZLE_OFFSET
	for k: int in weapon.pellets:
		var spread: float = deg_to_rad(_rng.randf_range(-0.5, 0.5) * weapon.spread_degrees)
		shots.fire(muzzle, aim.rotated(spread), weapon, weapon.shot_style())
	CueBus.play(StringName(weapon.fire_cue), muzzle, aim)
	camera.shot(aim, weapon.punch)
	if feel != null:
		_recoil = feel.recoil_pixels * weapon.punch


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
	meleed.emit(position, aim)
	CueBus.play(&"melee_swing", position, aim)
	if hits > 0:
		CueBus.play(&"melee_hit", position + aim * melee.def.reach * 0.5, aim)


## Re-sends health and weapon status (after the weapon is swapped).
func refresh_status() -> void:
	_emit_status()


func _emit_status() -> void:
	health_changed.emit(state.health, state.max_health())
	_emit_weapon()


func _emit_weapon() -> void:
	var names := PackedStringArray()
	for slot: int in Armament.SLOTS:
		var weapon: WeaponDef = armament.weapon_in(slot)
		names.append(weapon.display_name if weapon != null else "")
	weapon_changed.emit(names, armament.active)
