class_name RaidSandbox
extends Node2D
## Stage 1 raid sandbox: one test room, the player and a melee swarm on the
## shared ground flow field. Owns the simulations and steps them in a fixed
## order each physics tick: player, flow field, swarm, projectiles, cues.
## Keeps the swarm topped up to target_population from spawn points.

signal player_reset

const TILE_FLOOR_A := Vector2i(0, 0)
const TILE_FLOOR_B := Vector2i(1, 0)
const TILE_WALL := Vector2i(2, 0)
const MIN_SPAWN_DISTANCE := 320.0
const SPAWNS_PER_TICK := 6
const POPULATION_STEP := 50
const MAX_PROJECTILES := 256
const MAX_ENEMIES := 512

## Dev test room. '#' wall, 'S' enemy spawn, 'P' player start. Not the chunk
## format (that is Stage 4); this only exists to exercise the swarm.
const ROOM: Array[String] = [
	"############################################################",
	"#..........................................................#",
	"#.S...........................S.............S...........S..#",
	"#..........................................................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#...................##................#....................#",
	"#...................##................#....................#",
	"#.........##....................................##.........#",
	"#.........##....................................##.........#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#...........................##........#....................#",
	"#...........................##........#...............##..S#",
	"#...............P.....................#...............##...#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.....................................#....................#",
	"#.........##....................................##.........#",
	"#.........##....................................##.........#",
	"#...................##................#....................#",
	"#...................##................#....................#",
	"#.#####.#####.........................#....................#",
	"#...........#.........................#....................#",
	"#...........#..............................................#",
	"#....S......#.................S.............S...........S..#",
	"#...........#..............................................#",
	"############################################################",
]

@export var target_population: int = 150
@export var spawn_on_ready: bool = true
@export var invulnerable: bool = false
@export var reset_delay: float = 2.0
@export var rng_seed: int = 1

var grid: RoomGrid
var field: FlowField
var swarm: SwarmSim
var projectiles: ProjectileSim
var sim_usec: int = 0 ## Last physics tick's simulation time.
var frame_sim_usec: int = 0 ## Simulation time of every tick in the last frame.
var view_usec: int = 0 ## Last frame's time syncing views to the simulation.

var _rng := RandomNumberGenerator.new()
var _spawn_points: Array[Vector2] = []
var _player_start := Vector2.ZERO
var _reset_timer: float = 0.0
var _sim_accum_usec: int = 0

@onready var player: RaidPlayer = $Player
@onready var _floor: TileMapLayer = $Floor
@onready var _swarm_view: MultiMeshInstance2D = $SwarmView
@onready var _projectile_view: Node2D = $Projectiles
@onready var _effects: Node2D = $Effects
@onready var _hud: CanvasLayer = $Hud


func _ready() -> void:
	_rng.seed = rng_seed
	_build_room()
	swarm = SwarmSim.new(GameData.enemy("swarmer"), MAX_ENEMIES, grid.size_pixels())
	projectiles = ProjectileSim.new(MAX_PROJECTILES)
	_swarm_view.setup(MAX_ENEMIES)
	_connect_player()
	player.setup(GameData.player(), _player_start, rng_seed)
	_effects.melee_reach = player.melee.def.reach
	_effects.melee_arc_degrees = player.melee.def.arc_degrees
	_set_camera_limits()
	if spawn_on_ready:
		_top_up(target_population)


## Adds one enemy at a world position (tests and debug). Returns its index.
func spawn_enemy(at: Vector2) -> int:
	var index: int = swarm.spawn(at)
	swarm.reindex()
	return index


func _physics_process(delta: float) -> void:
	var start: int = Time.get_ticks_usec()
	player.physics_tick(delta, grid, swarm, projectiles)
	_update_field()
	var dealt: float = swarm.step(delta, grid, field, player.position, player.state.def.radius)
	if dealt > 0.0 and not invulnerable:
		player.take_hit(dealt)
	projectiles.step(delta, grid, swarm)
	_emit_cues()
	_tick_reset(delta)
	if spawn_on_ready and not player.state.is_dead():
		_top_up(SPAWNS_PER_TICK)
	sim_usec = Time.get_ticks_usec() - start
	_sim_accum_usec += sim_usec


func _process(_delta: float) -> void:
	var start: int = Time.get_ticks_usec()
	_swarm_view.sync(swarm)
	_projectile_view.sync(projectiles)
	view_usec = Time.get_ticks_usec() - start
	frame_sim_usec = _sim_accum_usec
	_sim_accum_usec = 0
	_hud.set_debug(
		"enemies %d/%d  fps %d  sim %.2f ms  [F1/F2 -/+%d]"
		% [
			swarm.count,
			target_population,
			Engine.get_frames_per_second(),
			sim_usec / 1000.0,
			POPULATION_STEP,
		]
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_more_enemies"):
		target_population = mini(target_population + POPULATION_STEP, MAX_ENEMIES)
	elif event.is_action_pressed("debug_fewer_enemies"):
		target_population = maxi(target_population - POPULATION_STEP, 0)


func _build_room() -> void:
	grid = RoomGrid.from_rows(PackedStringArray(ROOM))
	for y: int in ROOM.size():
		for x: int in ROOM[y].length():
			var cell := Vector2i(x, y)
			match ROOM[y][x]:
				"S":
					_spawn_points.append(RoomGrid.cell_center(cell))
				"P":
					_player_start = RoomGrid.cell_center(cell)
			var floor_tile: Vector2i = TILE_FLOOR_A if (x + y) % 2 == 0 else TILE_FLOOR_B
			_floor.set_cell(cell, 0, TILE_WALL if grid.is_solid(cell) else floor_tile)
	field = FlowField.new(grid)
	field.build(RoomGrid.world_to_cell(_player_start))


func _connect_player() -> void:
	player.health_changed.connect(_hud.set_health)
	player.weapon_changed.connect(_hud.set_weapon)
	player.died.connect(_on_player_died)


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue_for_hud)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue_for_hud)


func _set_camera_limits() -> void:
	var size: Vector2 = grid.size_pixels()
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = int(size.x)
	player.camera.limit_bottom = int(size.y)


func _update_field() -> void:
	var cell: Vector2i = RoomGrid.world_to_cell(player.position)
	if cell != field.target_cell:
		field.build(cell)


func _emit_cues() -> void:
	for at: Vector2 in projectiles.enemy_hits:
		CueBus.play(&"enemy_hit", at)
	for at: Vector2 in projectiles.wall_hits:
		CueBus.play(&"bullet_wall", at)
	for at: Vector2 in swarm.deaths:
		CueBus.play(&"enemy_death", at)
	projectiles.enemy_hits.clear()
	projectiles.wall_hits.clear()
	swarm.deaths.clear()


func _top_up(max_spawns: int) -> void:
	var spawned: int = 0
	while swarm.count < target_population and spawned < max_spawns:
		var at: Vector2 = _pick_spawn_point()
		if at == Vector2.INF:
			return
		swarm.spawn(at + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8)))
		spawned += 1
	if spawned > 0:
		swarm.reindex()


func _pick_spawn_point() -> Vector2:
	var far: Array[Vector2] = []
	for point: Vector2 in _spawn_points:
		if point.distance_to(player.position) >= MIN_SPAWN_DISTANCE:
			far.append(point)
	if far.is_empty():
		return Vector2.INF
	return far[_rng.randi_range(0, far.size() - 1)]


func _on_player_died() -> void:
	_hud.show_message("DOWN", reset_delay)
	_reset_timer = reset_delay


func _tick_reset(delta: float) -> void:
	if _reset_timer <= 0.0:
		return
	_reset_timer -= delta
	if _reset_timer <= 0.0:
		reset_sandbox()


## Clears enemies and shots and respawns the player at the start.
func reset_sandbox() -> void:
	swarm.clear()
	swarm.reindex()
	projectiles.clear()
	player.respawn(_player_start)
	field.build(RoomGrid.world_to_cell(_player_start))
	player_reset.emit()


func _on_cue_for_hud(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	if id == &"ammo_empty":
		_hud.show_message("OUT OF AMMO - PISTOL", 1.5)
