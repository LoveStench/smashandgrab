class_name RaidPlayer
extends Node2D
## The raid player: reads input-map actions, moves through the room grid,
## fires (primary, then pistol when out of ammo), melees and dashes.
## Stepped by the raid scene each physics tick so ordering is explicit.

signal health_changed(health: float, max_health: float)
signal weapon_changed(weapon_name: String, ammo: int, on_sidearm: bool)
signal died

const MUZZLE_OFFSET := 14.0
const HURT_FLASH_TIME := 0.12
const HURT_TINT := Color(2.5, 1.2, 1.2)

var state: PlayerState
var armament: Armament
var melee: MeleeAttack
var aim := Vector2.RIGHT

var _rng := RandomNumberGenerator.new()
var _hurt_flash: float = 0.0
var _mouse_screen := Vector2.INF

@onready var _sprite: Sprite2D = $Sprite
@onready var camera: Camera2D = $Camera


func setup(def: PlayerDef, spawn_at: Vector2, rng_seed: int) -> void:
	state = PlayerState.new(def)
	armament = Armament.new(
		GameData.weapon(def.primary_weapon),
		GameData.weapon(def.sidearm),
		def.starting_ammo,
	)
	melee = MeleeAttack.new(GameData.melee(def.melee))
	_rng.seed = rng_seed
	respawn(spawn_at)


func respawn(at: Vector2) -> void:
	state.reset()
	armament.ammo = state.def.starting_ammo
	position = at
	_emit_status()


func physics_tick(delta: float, grid: RoomGrid, swarm: SwarmSim, shots: ProjectileSim) -> void:
	state.tick(delta)
	armament.tick(delta)
	melee.tick(delta)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if state.is_dead():
		return
	_update_aim()
	_move(delta, grid)
	if Input.is_action_pressed("fire"):
		_fire(shots)
	if Input.is_action_pressed("melee"):
		_melee(swarm)


## Applies swarm contact damage.
func take_hit(amount: float) -> void:
	if state.take_damage(amount) <= 0.0:
		return
	_hurt_flash = HURT_FLASH_TIME
	health_changed.emit(state.health, state.def.max_health)
	if state.is_dead():
		CueBus.play(&"player_death", position)
		died.emit()
	else:
		CueBus.play(&"player_hurt", position)


func _process(_delta: float) -> void:
	rotation = aim.angle()
	_sprite.modulate = HURT_TINT if _hurt_flash > 0.0 else Color.WHITE
	_sprite.visible = not state.is_dead() if state != null else true


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_screen = (event as InputEventMouseMotion).position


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
	position = GridMover.move(grid, position, state.velocity(input) * delta, state.def.radius)


func _fire(shots: ProjectileSim) -> void:
	var weapon: WeaponDef = armament.try_fire()
	if weapon == null:
		return
	var spread: float = deg_to_rad(_rng.randf_range(-0.5, 0.5) * weapon.spread_degrees)
	var muzzle: Vector2 = position + aim * MUZZLE_OFFSET
	shots.fire(muzzle, aim.rotated(spread), weapon, 1 if weapon == armament.sidearm else 0)
	CueBus.play(StringName(weapon.fire_cue), muzzle, aim)
	if armament.just_emptied:
		CueBus.play(&"ammo_empty", position)
	_emit_weapon()


func _melee(swarm: SwarmSim) -> void:
	var hits: int = melee.swing(swarm, position, aim)
	if hits < 0:
		return
	CueBus.play(&"melee_swing", position, aim)
	if hits > 0:
		CueBus.play(&"melee_hit", position + aim * melee.def.reach * 0.5, aim)


func _emit_status() -> void:
	health_changed.emit(state.health, state.def.max_health)
	_emit_weapon()


func _emit_weapon() -> void:
	var weapon: WeaponDef = armament.current()
	weapon_changed.emit(weapon.display_name, armament.ammo, armament.is_on_sidearm())
