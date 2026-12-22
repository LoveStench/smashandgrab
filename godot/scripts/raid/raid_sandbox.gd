class_name RaidSandbox
extends Node2D
## Stage 1 raid sandbox: one test room, the player and a melee swarm on the
## shared ground flow field. Owns the simulations and steps them in a fixed
## order each physics tick: player, flow field, swarm, projectiles, cues.
## Keeps the swarm topped up to target_population from spawn points.
## Game feel (data/feel.json): hitstop freezes the tick on kills and melee
## hits; gore is cosmetic and stepped per frame with the views. F3 opens the
## tuning panel.

signal player_reset

const TILE_FLOOR_A := Vector2i(0, 0)
const TILE_FLOOR_B := Vector2i(1, 0)
const TILE_WALL := Vector2i(2, 0)
const MIN_SPAWN_DISTANCE := 320.0
const SPAWNS_PER_TICK := 6
const POPULATION_STEP := 50
const MAX_PROJECTILES := 256
const MAX_ENEMIES := 512
const MAX_DROPLETS := 1024
const MAX_STAINS := 16384 ## New stains per frame, at most; painted stains stay for good.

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
var fields: FieldPair
var raid_def: RaidDef
var swarm: SwarmSim
var projectiles: ProjectileSim
var feel: FeelDef
var gore: GoreSim
var sim_usec: int = 0 ## Last physics tick's simulation time.
var frame_sim_usec: int = 0 ## Simulation time of every tick in the last frame.
## The time of each physics tick in the last frame (the frame probes judge per tick).
var frame_tick_usecs := PackedInt32Array()
var view_usec: int = 0 ## Last frame's time syncing views to the simulation.

var _rng := RandomNumberGenerator.new()
var _spawn_points: Array[Vector2] = []
var _player_start := Vector2.ZERO
var _reset_timer: float = 0.0
var _sim_accum_usec: int = 0
var _tick_usecs := PackedInt32Array()
var _hitstop := Hitstop.new()

@onready var player: RaidPlayer = $Player
@onready var _floor: TileMapLayer = $Floor
@onready var _swarm_view: MultiMeshInstance2D = $SwarmView
@onready var _projectile_view: Node2D = $Projectiles
@onready var _effects: Node2D = $Effects
@onready var _hud: CanvasLayer = $Hud
@onready var _gore_stains: Node2D = $GoreStains
@onready var _gore_droplets: MultiMeshInstance2D = $GoreDroplets
@onready var _gibs: GibView = $Gibs
@onready var tuning: TuningPanel = $Tuning


func _ready() -> void:
	_rng.seed = rng_seed
	raid_def = GameData.raid()
	_build_room()
	swarm = SwarmSim.new(GameData.enemy("swarmer"), MAX_ENEMIES, grid.size_pixels())
	projectiles = ProjectileSim.new(MAX_PROJECTILES)
	_swarm_view.setup(MAX_ENEMIES)
	_connect_player()
	player.setup(GameData.player(), _player_start, rng_seed)
	_setup_feel()
	_add_tuning_sources()
	_set_camera_limits()
	if spawn_on_ready:
		_top_up(target_population)


## Adds one enemy at a world position (tests and debug). Returns its index.
func spawn_enemy(at: Vector2) -> int:
	var index: int = swarm.spawn(at)
	swarm.reindex()
	return index


func _physics_process(delta: float) -> void:
	if _hitstop.tick(delta):
		return
	var start: int = Time.get_ticks_usec()
	player.mouse_blocked = tuning.wants_mouse()
	player.physics_tick(delta, grid, swarm, projectiles)
	_update_field()
	swarm.agro_radius = raid_def.agro_radius
	var dealt: float = swarm.step(
		delta,
		grid,
		fields.ground,
		player.position,
		player.state.def.radius,
		fields.air,
	)
	if dealt > 0.0 and not invulnerable:
		player.take_hit(dealt, true)
	projectiles.step(delta, grid, swarm)
	_emit_cues()
	_tick_reset(delta)
	if spawn_on_ready and not player.state.is_dead():
		_top_up(SPAWNS_PER_TICK)
	sim_usec = Time.get_ticks_usec() - start
	_sim_accum_usec += sim_usec
	_tick_usecs.append(sim_usec)


func _process(delta: float) -> void:
	var start: int = Time.get_ticks_usec()
	_swarm_view.sync(swarm)
	_projectile_view.sync(projectiles)
	_step_gore(delta)
	view_usec = Time.get_ticks_usec() - start
	frame_sim_usec = _sim_accum_usec
	_sim_accum_usec = 0
	frame_tick_usecs = _tick_usecs
	_tick_usecs = PackedInt32Array()
	_hud.set_debug(
		"enemies %d/%d  fps %d  sim %.2f ms  [F1/F2 -/+%d]  [F3 tuning]"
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
	fields = FieldPair.new(grid, raid_def.field_box())
	fields.build_now(RoomGrid.world_to_cell(_player_start))


func _setup_feel() -> void:
	feel = GameData.feel()
	player.set_feel(feel)
	_hud.set_feel(feel)
	_effects.melee_def = player.melee.def
	_effects.feel = feel
	gore = GoreSim.new(feel, MAX_DROPLETS, MAX_STAINS, rng_seed)
	_gore_stains.setup(grid.size_pixels())
	_gore_droplets.setup(MAX_DROPLETS)
	var gib_textures: Array[Texture2D] = [SpriteBatch.base_frame(_swarm_view.texture)]
	_gibs.textures = gib_textures
	_gore_stains.gib_textures = gib_textures


## The tuning panel edits these defs in place, so the game sees changes at once.
func _add_tuning_sources() -> void:
	tuning.add_source("Feel", "feel.json", feel, FeelDef.SCHEMA)
	tuning.add_source("Raid", "raid.json", raid_def, RaidDef.SCHEMA)
	tuning.add_source("Player", "player.json", player.state.def, PlayerDef.SCHEMA)
	tuning.add_source("Swarmer", "enemies/swarmer.json", swarm.enemy_def(), EnemyDef.SCHEMA)
	for slot: int in Armament.SLOTS:
		var weapon: WeaponDef = player.armament.weapon_in(slot)
		if weapon != null:
			tuning.add_source(
				weapon.display_name,
				"weapons/%s.json" % weapon.id,
				weapon,
				WeaponDef.SCHEMA,
			)
	tuning.add_source(
		"Punch",
		"melee/%s.json" % player.melee.def.id,
		player.melee.def,
		MeleeDef.SCHEMA,
	)


func _step_gore(delta: float) -> void:
	gore.step(delta, grid)
	for at: Vector2 in gore.landings:
		CueBus.play(&"gore_spatter", at)
	gore.landings.clear()
	_gibs.sync(gore)
	_gore_stains.sync(gore)
	_gore_droplets.sync(gore)


## Low-health heartbeat (Draft 29), at the player.
func _on_heartbeat() -> void:
	CueBus.play(&"low_health_heartbeat", player.position)


func _connect_player() -> void:
	player.health_changed.connect(_hud.set_health)
	_hud.connect("heartbeat", _on_heartbeat)
	player.weapon_changed.connect(_hud.set_weapon)
	player.died.connect(_on_player_died)


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


func _set_camera_limits() -> void:
	var size: Vector2 = grid.size_pixels()
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = int(size.x)
	player.camera.limit_bottom = int(size.y)


func _update_field() -> void:
	fields.update(RoomGrid.world_to_cell(player.position))


func _emit_cues() -> void:
	for at: Vector2 in projectiles.enemy_hits:
		CueBus.play(&"enemy_hit", at)
	for at: Vector2 in projectiles.wall_hits:
		CueBus.play(&"bullet_wall", at)
	var droplets: int = GoreSim.droplet_share(feel, swarm.deaths.size())
	for k: int in swarm.deaths.size():
		var at: Vector2 = swarm.deaths[k]
		var direction: Vector2 = swarm.death_directions[k]
		CueBus.play(&"enemy_death", at, direction)
		CueBus.play(&"gore_splat", at, direction)
		gore.burst(at, direction, swarm.enemy_def().gibs, 0, droplets)
	projectiles.clear_hits()
	swarm.deaths.clear()
	swarm.death_directions.clear()
	swarm.death_types.clear()
	swarm.death_sources.clear()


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
	gore.clear()
	player.respawn(_player_start)
	fields.build_now(RoomGrid.world_to_cell(_player_start))
	player_reset.emit()


func _on_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	if feel == null:
		return
	match id:
		&"enemy_death":
			_hitstop.request(feel.hitstop_kill, feel.hitstop_min_interval)
		&"player_hurt":
			_hitstop.request(feel.hitstop_hurt, feel.hitstop_min_interval)
		&"stim_use":
			_hud.flash_stim()
		&"melee_hit":
			_hitstop.request(feel.hitstop_melee, 0.0)
