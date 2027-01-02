class_name RaidLevel
extends Node2D
## One raid: in a level generated from chunks for the chosen hulk (Stage 4;
## generated), or in the hand-made TestLevel (tests, perf probes and the
## F8 dev key; Stage 4 plan D10). Walk in from the dock, fight the
## full roster, nests, packs and the stream that threat draws, close
## bulkheads, watch the oxygen, set off a life pod and board it, or die. Owns the
## simulations and steps them in a fixed order each physics tick; the rules
## live in RaidRun, Bulkheads, CreatureDirector and the sims.
## F1/F2 change a debug population of awake mixed enemies; F3 tuning; F4
## cycles the weapon in hand between the guns; F6 adds the
## dev quest item to the haul, F7 empties the session stash, F8 restarts on
## the other level source (generated or test level). F at a bit door with
## enough bits opens it. When the run is over, F leaves the end panel: under
## Main (`driven`) the raid reports a RaidResult and Main shows the pod
## screen or the mothership (Stage 5); on its own (tests, probes) it
## restarts.

signal run_ended(outcome: String)
## Standalone only: F after the run, just before the restart.
signal restart_requested
## Driven only: F after the run hands the result to Main.
signal finished(result: RaidResult)
## Driven only: F8 asks Main for a raid on the other level source.
signal switch_requested(use_generated: bool)

## The dev story quest item F6 adds (never in a loot table until quest rooms exist).
const DEV_QUEST_ITEM := "flight_recorder"
## The cue for reaching each threat rank (C is silent).
const RANK_CUES: Array[StringName] = [&"", &"style_b", &"style_a", &"style_s"]
const PAUSE_MENU := preload("res://scenes/ui/pause_menu.tscn")
const MAX_ENEMIES := 640
const MAX_PROJECTILES := 320
const MAX_ENEMY_SHOTS := 256
const GORE_STAINS := preload("res://scripts/raid/gore_stain_view.gd")
const MAX_DROPLETS := 1024
## Spatter cues played per frame at most (the rest of a mass kill lands quietly).
const MAX_SPATTER_CUES := 6
## Enemies this far past the screen edge still step every tick (SwarmSim half rate).
const FULL_RATE_MARGIN := 64.0
## A wave's growl is heard from this far to the side it comes from.
const WARNING_DISTANCE := 260.0
const MAX_STAINS := 16384
const POPULATION_STEP := 50
const SPAWNS_PER_TICK := 8
const MASK_ROWS := 5
const CREATURE_ART := "res://assets/art/raid/%s.png"
## Every creature this level can hold; type index = position here.
const CREATURES: Array[String] = [
	"swarmer",
	"spitter",
	"drifter",
	"brute",
	"bloater",
	"lasso",
	"howler",
	"nest",
	"scorpion",
	"seeder",
]
## Creatures with an elite version (Draft 41; Good Luck! hulks). Brutes join
## them at the Fifth Deepening (Draft 59).
const ELITE_KINDS: Array[String] = ["swarmer", "spitter", "drifter", "lasso"]
const ELITE_BRUTE := "brute"
const DEBUG_MIX: Array[String] = [
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"swarmer",
	"spitter",
	"spitter",
	"spitter",
	"drifter",
	"drifter",
	"drifter",
	"bloater",
	"bloater",
	"lasso",
	"howler",
	"brute",
]
## Formation of a roaming pack round its start (cells), filled in order.
const PACK_FORMATION: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(0.7, 0),
	Vector2(0, 0.7),
	Vector2(0.7, 0.7),
	Vector2(-0.7, 0),
	Vector2(0, -0.7),
	Vector2(-0.7, -0.7),
	Vector2(0.7, -0.7),
]
## The static nerve's shock ring.
const STATIC := Color("7fe0ff")
const HALF_SCREEN := Vector2(480, 270)
## Guns the dev key (F4) cycles through, in order.
const DEV_WEAPONS: Array[String] = [
	"rifle",
	"smg",
	"shotgun",
	"rpg",
	"revolver",
	"minigun",
	"nailgun",
	"flamethrower",
	"sawn_off",
	"rail_lance",
	"saw_launcher",
	"harpoon_cannon",
	"hand_cannon",
	"grenade_launcher",
	"cluster_mortar",
	"mine_layer",
	"drop_turret",
	"tar_gun",
	"arc_gun",
	"plague_darts",
	"prospector",
	"siren_gun",
	"maw",
	"spine_thrower",
	"bile_gland",
	"brood_sac",
	"optic_nerve",
	"heartstring",
]

@export var rng_seed: int = 1
@export var invulnerable: bool = false
@export var place_sleepers: bool = true
## Enemies keep arriving with threat, and the horde with a life pod (off in
## tests that need a still level).
@export var arrivals: bool = true
## Awake mixed enemies kept topped up (debug and perf probe); 0 = off.
@export var debug_population: int = 0
@export var restart_on_interact: bool = true
@export var write_run_log: bool = true
## Main sets this: F after the run reports the result instead of restarting.
@export var driven: bool = false
## What Main launched with (gun and supplies); null on its own, which keeps
## player.json's starting gun and supplies.
var run_kit: RunKit
## Main sets this after the launch: the raid opens with the insertion intro
## (D8, Stage 6) at the dock, and waits for it.
var insertion: bool = false
var intro: InsertionIntro
## The first run's steps, or null when this save has none (Draft 94).
var lessons: RaidLessons
## Tests can swap in a small level (same legend as TestLevel.ROWS).
@export var rows_override: PackedStringArray = PackedStringArray()
## Build the level from the session's hulk (the game sets this; tests and
## probes leave it off and get the test level).
@export var generated: bool = false
## Tests can give the test level a difficulty; null uses the hulk's.
var difficulty_override: DifficultyDef
## Tests can put a prize on the test level: which one, and on which tile.
var prize_override: String = ""
var prize_cell_override := Vector2i.ZERO
## Tests can put machines on the test level.
var machine_override: Array[MachineSite] = []
## Tests can grow tall plants on the test level, on these tiles.
var plants_override: Array[Vector2i] = []

var layout: LevelLayout
## The generated level (null on the test level or a rows override).
var level: GeneratedLevel
var grid: RoomGrid
var fields: FieldPair
var raid_def: RaidDef
var swarm: SwarmSim
## Section timings for the perf probes (off unless a probe enables it).
var profiler := SectionProfiler.new()
var projectiles: ProjectileSim
## What the new guns do besides plain shots (Draft 53).
var rig: GunRig
## What the guns' mods pay for kills.
var mod_kills := ModKills.new()
## The gear worn this raid (Draft 53).
var gear: RaidGear
## What its build lines do (Draft 76).
var gear_effects: GearEffects
var shots: EnemyShotSim
var director: CreatureDirector
## The horde comes in waves from rank B (Draft 66).
var waves: HordeWaves
## The shooters that end a wave from rank A with a bullet pattern (Draft 68).
var troop: ShooterTroop
var captain := Captain.new()
var bulkheads: Bulkheads
var containers: Containers
var run: RaidRun
## Sends sleepers at the player after a quiet spell (Draft 29).
var hunters: HunterCall
## Whether the Scorpion is on this hulk, and when.
var stalker: StalkerCall
## The Scorpion, the stalker (Stage 16).
var scorpion: RaidScorpion
## Which kills leave a monster part (Draft 59).
var parts: PartDrops
var feel: FeelDef
var gore: GoreSim
var loot: RaidLoot
var consumables: Consumables
## Stims and grenades (Q and G); consumables is its carried counts.
var kit: RaidKit
var vending: Vending
var bit_doors: BitDoors
## This run's buffs (Draft 50): dropped by elites and nests, or brought in
## by the run kit. buff_pickups holds the power-ups on their way to you.
var buffs: RunBuffs
var buff_pickups: BuffPickups
## Pick one of three after every third wave (Draft 68).
var picks: RaidPicks
## The hulk's one prize (Draft 68); null on a hulk with none.
var prize: RaidPrize
## The hulk's machines (Draft 86).
var machines: RaidMachines
## What grows on the hulk and can be cut (Draft 110).
var greenery: Greenery
## Off in the raid perf probes, which hold the player's load fixed (a
## dropped buff makes the bot fire faster and kill more mid-probe).
var drop_buffs: bool = true
var sim_usec: int = 0
var frame_sim_usec: int = 0
## The time of each physics tick in the last frame (the frame probes judge per tick).
var frame_tick_usecs := PackedInt32Array()
var view_usec: int = 0
## Loot's share of the last physics tick (step) and frame (view sync), for the probe.
var loot_sim_usec: int = 0
var loot_view_usec: int = 0

var _rng := RandomNumberGenerator.new()
var _type_of: Dictionary[String, int] = { }
var _hitstop := Hitstop.new()
var _sim_accum_usec: int = 0
var _tick_usecs := PackedInt32Array()
var _toggle_requested: bool = false
var _last_hurt: String = "swarm"
var _tally := RunTally.new()
var _ended: bool = false
var _greeted: bool = false
var _dev_weapons: Array[WeaponDef] = []
## Buff bonuses already applied where the raid adds them to a running value.
var _buff_magnet: float = 0.0
var _buff_air: float = 0.0
## What was carried when the run ended (kept for the summary and log after
## a death empties the haul).
var _haul_at_end: RaidHaul
var pod_def: PodDef = GameData.pod()
## Quartermaster and freebie numbers (Main shares its own; F3 tunes them).
var mothership_def: MothershipDef = GameData.mothership()
var _finished_sent: bool = false
var _pause_menu: PauseMenu
var _vent_view: VentView
var _bit_door_view: BitDoorView
var _prop_tops: PropTops
var _block_hint: BlockHint
var _gloom: PrizeGloom
var _plants_view: PlantsView
var _stubs_view: PlantsView
var _scraps: PlantScraps
## The arrows on the HUD, and the shape of the level for the minimap (Draft 102).
var pointers: RaidPointers
var map: LevelMap

## The front-facing tiles and the Flesh growth over them (_paint_floor).
var hulk_tiles: TileMapLayer
var hulk_growth: TileMapLayer
var _floor_plan: FloorPlan
## What is left to build (see _building).
var _to_build: Array[Callable] = []
## Built a step at a time by whoever staged it, not all at once in _ready.
var _staged: bool = false
## Pictures to load before that, whatever the hulk, and those that are.
var _to_warm := PackedStringArray()
var _warmed: Array[Resource] = []
## Things the arrows still need a search for.
var _to_search := PackedVector2Array()
## Where blood may land, filled in MASK_ROWS at a time.
var _gore_mask: Image
var _masked: int = 0

@onready var player: RaidPlayer = $Player
@onready var _floor: TileMapLayer = $Floor
@onready var _gap_cover: TileMapLayer = $GapCover
@onready var _swarm_view: SwarmTypeViews = $Swarm
@onready var _projectile_view: Node2D = $Projectiles
@onready var _enemy_shot_view: EnemyShotView = $EnemyShots
@onready var _lasso_view: LassoView = $Lasso
@onready var _howler_view: HowlerView = $Howlers
@onready var _bulkhead_view: BulkheadView = $Bulkheads
@onready var _container_view: ContainerView = $Containers
@onready var _pod_view: PodView = $Pods
@onready var _effects: Node2D = $Effects
@onready var _hud: CanvasLayer = $Hud
@onready var _gore_stains: Node2D = $GoreStains
@onready var _gore_droplets: MultiMeshInstance2D = $GoreDroplets
@onready var _gibs: GibView = $Gibs
@onready var _loot_layer: LootLayer = $Loot
@onready var tuning: TuningPanel = $Tuning

var _vending_view: VendingView


func _ready() -> void:
	raid_def = GameData.raid()
	_to_warm = _pictures()
	_to_build = _building()
	if _staged:
		_show_all(false)
	else:
		finish_build()


## What building the raid takes, in order. Each goes in a frame of its own
## under the launch (Draft 104), so keep every one of them short.
func _building() -> Array[Callable]:
	return [
		_load_level,
		_map_level,
		_add_tiles.bind(0),
		_add_tiles.bind(1),
		_add_tiles.bind(2),
		_add_tiles.bind(3),
		_paint_floor,
		_build_swarm,
		_build_things,
		_build_rules,
		_build_fields,
		_setup_views,
		_connect_player,
		_setup_player,
		_setup_loot,
		_limit_loot,
		_setup_parts,
		_setup_kit,
		_setup_buffs,
		_setup_level_views,
		_place_quest_items,
		_setup_feel,
		_mask_gore,
		_setup_gore,
		_setup_space,
		_place_creatures,
		_setup_pointers,
		_search_routes,
		_setup_guides,
		_finish_setup,
	]


## The big sheets that any hulk may need, and the hull the launch flies into.
func _pictures() -> PackedStringArray:
	var paths := PackedStringArray()
	for id: String in CREATURES:
		paths.append(CREATURE_ART % id)
	for biome: String in EntryHull.BIOMES:
		paths.append(EntryHull.SHEET % biome)
		if ResourceLoader.exists(HulkTiles.atlas_path(biome)):
			paths.append(HulkTiles.atlas_path(biome))
	return paths


## Loads one of them and keeps it. Can go on before the hulk is chosen.
func warm_step() -> void:
	if _to_warm.is_empty():
		return
	_warmed.append(load(_to_warm[0]))
	_to_warm.remove_at(0)


## Does the next thing there is to build. True once all of it is.
func build_step() -> bool:
	var from: int = Time.get_ticks_usec()
	if not _to_warm.is_empty():
		warm_step()
		SlowLog.note("raid picture", from)
	elif not _to_build.is_empty():
		var next: Callable = _to_build.pop_front()
		next.call()
		SlowLog.note("raid build " + next.get_method(), from)
	return _to_build.is_empty()


func is_built() -> bool:
	return _to_build.is_empty()


## Builds what is left, now, and shows it.
func finish_build() -> void:
	while not build_step():
		pass
	_show_all(true)


## Hidden while it is half built, so that nothing draws what is not there yet.
func _show_all(shown: bool) -> void:
	visible = shown
	_hud.visible = shown


func _map_level() -> void:
	_rng.seed = rng_seed
	grid = layout.grid
	if map == null:
		map = LevelMap.of(layout, level)


## The tiles of the hulk's biome `i`, if it has that many (_paint_floor uses them).
func _add_tiles(i: int) -> void:
	_floor_plan.painter.add_biome(i)


func _setup_views() -> void:
	_wire_swarm()
	_add_over_views()
	_container_view.setup(containers, _biome_of_cell)


func _setup_player() -> void:
	player.setup(GameData.player(), layout.player_start, rng_seed)
	player.last_chance = _last_chance


func _place_creatures() -> void:
	if place_sleepers:
		_place_sleepers()
		_place_packs()


func _finish_setup() -> void:
	tuning.fill_on_open(_add_tuning_sources)
	_update_hud()
	lessons = RaidLessons.of(self)
	if insertion:
		_start_insertion()


## The arrows: a search of the level for each thing they may lead to.
func _setup_pointers() -> void:
	var rooms: LevelMap = map if level != null else null
	pointers = RaidPointers.new(self, RouteGuide.new(grid, map.open, bit_doors, rooms))
	_to_search = pointers.things()


## One of them; comes round again until they are done.
func _search_routes() -> void:
	if _to_search.is_empty():
		return
	pointers.guide.prepare(_to_search[0])
	_to_search.remove_at(0)
	_to_build.push_front(_search_routes)


## The arrows' first look and the minimap.
func _setup_guides() -> void:
	pointers.look()
	_hud.minimap().map = map
	_hud.minimap().show_view(Settings.values.map_view as Minimap.View)
	_show_shut_doors()


## Bars across what is shut now, in tiles.
func _show_shut_doors() -> void:
	var shut: Array[Rect2] = []
	var tile: float = 1.0 / RoomGrid.TILE
	for i: int in bulkheads.count():
		if bulkheads.states[i] == Bulkheads.State.CLOSED:
			var box: Rect2 = bulkheads.bounds(i)
			shut.append(Rect2(box.position * tile, box.size * tile))
	for i: int in bit_doors.count():
		if not bit_doors.is_open(i):
			var box: Rect2 = bit_doors.bounds(i)
			shut.append(Rect2(box.position * tile, box.size * tile))
	_hud.minimap().shut = shut


func is_ended() -> bool:
	return _ended


## Corner, over the fight, off; the game remembers which.
func _next_map_view() -> void:
	Settings.values.map_view = _hud.minimap().next_view()
	Settings.changed()
	CueBus.play(&"ui_select", player.position)


## Call before adding to the tree: the raid is not built yet (call build_step
## until it is) and stands still, silent, hidden and with its camera off, under
## whatever is showing, until reveal().
func stage() -> void:
	_staged = true
	$AudioPool.set("muted", true)
	process_mode = Node.PROCESS_MODE_DISABLED
	($Player/Camera as Camera2D).enabled = false


## Starts a staged raid.
func reveal() -> void:
	finish_build()
	$AudioPool.set("muted", false)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player.camera.enabled = true
	player.camera.make_current()
	player.camera.reset_smoothing()


## The level to play: a test override, the session hulk's generated level
## (its seed drives the raid; its difficulty the enemies), or the test
## level. A hulk whose level cannot be built falls back to the test level.
## A generated level comes laid out and painted (LevelPrebuild).
func _load_level() -> void:
	var rows := PackedStringArray(TestLevel.ROWS)
	if not rows_override.is_empty():
		rows = rows_override
	elif generated:
		var build: LevelPrebuild = Session.take_build()
		var built: GeneratedLevel = build.take()
		if built.problems.is_empty():
			level = built
			rng_seed = level.hulk.level_seed
			layout = build.layout
			_floor_plan = build.floor_plan
			map = build.map
			return
		push_error("level for %s failed: %s" % [built.hulk.name, built.problems])
	layout = LevelLayout.parse(rows)
	_floor_plan = FloorPlan.build(layout.grid, null, GameData.hulk_tiles(), rng_seed)


## Over the player: the tops of tall things, and what is stopping you.
func _add_over_views() -> void:
	_prop_tops = PropTops.new()
	_prop_tops.name = "PropTops"
	add_child(_prop_tops)
	move_child(_prop_tops, player.get_index() + 1)
	_container_view.tops = _prop_tops
	_block_hint = BlockHint.new()
	_block_hint.name = "BlockHint"
	_block_hint.box_at = _thing_blocking
	add_child(_block_hint)
	move_child(_block_hint, _prop_tops.get_index() + 1)


## The box of the thing that stops the player at `cell`; empty for a plain
## wall and for open floor.
func _thing_blocking(cell: Vector2i) -> Rect2:
	if not grid.stops_player(cell):
		return Rect2()
	if containers.index_at(cell) >= 0:
		return containers.bounds(containers.index_at(cell))
	if bulkheads.index_at(cell) >= 0:
		return bulkheads.bounds(bulkheads.index_at(cell))
	if machines.solid_at(cell).has_area():
		return machines.solid_at(cell)
	var own: bool = layout.vending_cells.has(cell) or grid.is_vent(cell) or grid.is_gap(cell)
	for i: int in bit_doors.count():
		if bit_doors.cells(i).has(cell):
			return bit_doors.bounds(i)
	if prize != null and RoomGrid.world_to_cell(prize.at) == cell:
		own = true
	return Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE) if own else Rect2()


## Vent grates (over the swarm) and bit doors (over the bulkheads).
func _setup_level_views() -> void:
	_vent_view = VentView.new()
	_vent_view.name = "Vents"
	add_child(_vent_view)
	# Over the swarm and howlers: enemies in a vent pass under its grate.
	move_child(_vent_view, _howler_view.get_index() + 1)
	_vent_view.setup(grid, layout.vent_cells, _biome_of_cell)
	_add_gun_view("GunFloor", _swarm_view.get_index(), true)
	_add_gun_view("GunAir", _projectile_view.get_index() + 1, false)
	var pattern_view := PatternView.new()
	pattern_view.name = "Patterns"
	pattern_view.troop = troop
	add_child(pattern_view)
	move_child(pattern_view, _enemy_shot_view.get_index())
	_add_captain_view("CaptainRing", _swarm_view.get_index(), true)
	_add_captain_view("CaptainCrown", pattern_view.get_index(), false)
	_bit_door_view = BitDoorView.new()
	_bit_door_view.name = "BitDoors"
	add_child(_bit_door_view)
	move_child(_bit_door_view, _bulkhead_view.get_index() + 1)
	if prize != null:
		_add_prize_views()
	_add_machine_views()
	_add_plant_views()
	scorpion.add_views()


## Under the player: what the Scorpion set leaves behind and throws.
func _add_barrel_view() -> void:
	var view := BarrelView.new()
	view.name = "Barrel"
	view.barrel = gear_effects.barrel
	view.player = player
	view.sprite = player.get_node("Sprite")
	view.texture_of = _swarm_view.texture_of
	add_child(view)
	move_child(view, player.get_index())


## The red words as it arrives (RaidScorpion).
func say_hunted(line: String) -> void:
	($Callouts as RaidCallouts).alarm(line)


func _add_captain_view(view_name: String, index: int, below: bool) -> void:
	var view := CaptainView.new()
	view.name = view_name
	view.captain = captain
	view.player = player
	view.below = below
	view.visible = false
	add_child(view)
	move_child(view, index)


## The prize on the floor, and the dark that pulling a core brings.
func _add_prize_views() -> void:
	var view := PrizeView.new()
	view.name = "Prize"
	view.prize = prize
	view.tops = _prop_tops
	view.player = player
	add_child(view)
	move_child(view, _container_view.get_index() + 1)
	_gloom = PrizeGloom.new()
	_gloom.name = "Gloom"
	_gloom.player = player
	add_child(_gloom)
	move_child(_gloom, _projectile_view.get_index())


## Their floor goes over the blood and under all else; the rest goes over the
## creatures and you, under enemy fire.
func _add_machine_views() -> void:
	var floor_view := MachineFloorView.new()
	floor_view.name = "MachineFloor"
	floor_view.machines = machines
	floor_view.player = player
	floor_view.tops = _prop_tops
	add_child(floor_view)
	move_child(floor_view, _gore_stains.get_index() + 1)
	var view := MachineView.new()
	view.name = "Machines"
	view.machines = machines
	view.player = player
	add_child(view)
	move_child(view, player.get_index() + 1)


## Stubble under the creatures; over them the plants, what flies off them, the
## seeds and the vines.
func _add_plant_views() -> void:
	_stubs_view = PlantsView.new()
	_stubs_view.name = "Stubs"
	_plants_view = PlantsView.new()
	_plants_view.name = "Plants"
	_scraps = PlantScraps.new()
	_scraps.name = "PlantScraps"
	var seeds_view := SeedsView.new()
	seeds_view.name = "Seeds"
	seeds_view.seeds = greenery.seeds
	var vines_view := VinesView.new()
	vines_view.name = "Vines"
	vines_view.vines = greenery.vines
	vines_view.player = player
	add_child(_stubs_view)
	move_child(_stubs_view, _swarm_view.get_index())
	var at: int = _howler_view.get_index() + 1
	for view: Node2D in [vines_view, seeds_view, _scraps, _plants_view]:
		add_child(view)
		move_child(view, at)
	_stubs_view.setup(greenery.plants, player, swarm, true)
	_plants_view.setup(greenery.plants, player, swarm, false)


func _add_gun_view(view_name: String, index: int, below: bool) -> void:
	var view := GunView.new()
	view.name = view_name
	view.setup(rig, swarm, player, below)
	add_child(view)
	move_child(view, index)


## Each quest item lies on the floor of its quest room.
func _place_quest_items() -> void:
	if level == null:
		return
	for cell: Vector2i in level.quest_items:
		loot.ground.add_piece(RoomGrid.cell_center(cell), level.quest_items[cell], 1)


## Adds one enemy (tests and debug). Returns its index, or -1 if full.
func spawn_enemy(at: Vector2, creature: String = "swarmer", is_awake: bool = true) -> int:
	var index: int = swarm.spawn(at, _type_of[creature], is_awake)
	swarm.reindex()
	return index


## Dev: swaps the weapon in hand to the next gun in DEV_WEAPONS. Returns its id.
func cycle_weapon() -> String:
	var held: Armament = player.armament
	var next: int = (DEV_WEAPONS.find(held.current().id) + 1) % DEV_WEAPONS.size()
	held.set_weapon(held.active, _dev_guns()[next])
	player.refresh_status()
	CueBus.play(&"weapon_swap", player.position)
	return DEV_WEAPONS[next]


func type_of(creature: String) -> int:
	return _type_of[creature]


func hud() -> CanvasLayer:
	return _hud


func effects() -> Node2D:
	return _effects


func swarm_view() -> SwarmTypeViews:
	return _swarm_view


func lasso_view() -> LassoView:
	return _lasso_view


func container_view() -> ContainerView:
	return _container_view


func howler_view() -> HowlerView:
	return _howler_view


func _physics_process(delta: float) -> void:
	if _hitstop.tick(delta) or _ended:
		return
	if intro != null and intro.holding():
		intro.advance(delta)
		return
	if not _greeted:
		_greet()
	var start: int = Time.get_ticks_usec()
	profiler.begin()
	player.mouse_blocked = tuning.wants_mouse()
	player.physics_tick(delta, grid, swarm, projectiles)
	_tick_bulkheads()
	profiler.lap("sim_player")
	fields.update(RoomGrid.world_to_cell(player.position))
	profiler.lap("sim_fields")
	director.before_swarm(delta, player.position, run.threat)
	profiler.lap("sim_idle_nests")
	_step_enemies(delta)
	swarm.status.step(delta, swarm, grid)
	projectiles.step(delta, grid, swarm)
	rig.step(delta, grid, swarm)
	_step_gear(delta)
	_step_kit(delta)
	_step_picks(delta)
	_step_machines(delta)
	_step_greenery(delta)
	_rocket_blasts()
	_tick_vending(delta)
	profiler.lap("sim_projectiles")
	if not player.state.is_dead():
		var loot_start: int = Time.get_ticks_usec()
		loot.step(delta, grid, player.position)
		loot_sim_usec = Time.get_ticks_usec() - loot_start
		buff_pickups.step(delta, player.position)
	profiler.lap("sim_loot")
	_hurt(director.on_deaths(player.position, player.state.def.radius), "bloater")
	scorpion.after_swarm()
	troop.on_deaths(swarm, shots)
	_step_captain()
	_step_prize(delta)
	_blast_containers()
	_hurt(run.tick(delta, player.position), "oxygen")
	_tally.tick(delta, player.armament.current().id, run.threat.rank())
	_spawn_arrivals(delta)
	_call_stalker()
	_top_up_debug()
	profiler.lap("sim_rules_spawns")
	_emit_combat_cues()
	_emit_gun_cues()
	picks.emit_cues()
	_emit_gear_cues()
	_emit_creature_cues(delta)
	_emit_raid_cues()
	_loot_layer.emit_cues()
	_check_end()
	profiler.lap("sim_cues")
	sim_usec = Time.get_ticks_usec() - start
	_sim_accum_usec += sim_usec
	_tick_usecs.append(sim_usec)


func _process(delta: float) -> void:
	var start: int = Time.get_ticks_usec()
	profiler.begin()
	_swarm_view.sync(swarm)
	profiler.lap("view_swarm")
	_projectile_view.sync(projectiles)
	_enemy_shot_view.sync(shots)
	_lasso_view.sync(swarm, director.lasso, player.position)
	profiler.lap("view_shots_lasso")
	_howler_view.sync(swarm, delta)
	_sync_plants(delta)
	profiler.lap("view_howler")
	_bulkhead_view.sync(bulkheads, _bulkhead_in_reach(), delta)
	_bit_door_view.sync(bit_doors, _bit_door_in_reach(), delta)
	_vending_view.sync(loot.haul.bits, _vending_in_reach())
	_pod_view.sync(run.pods, raid_def.pod_radius, _pod_in_reach(), delta)
	_container_view.sync(delta)
	_prop_tops.sync(player.position)
	_block_hint.sync(player.position, player.pushing, player.state.def.radius, delta)
	profiler.lap("view_things")
	_step_gore(delta)
	profiler.lap("view_gore")
	var loot_start: int = Time.get_ticks_usec()
	_loot_layer.sync(delta, player.position)
	loot_view_usec = Time.get_ticks_usec() - loot_start
	view_usec = Time.get_ticks_usec() - start
	frame_sim_usec = _sim_accum_usec
	_sim_accum_usec = 0
	frame_tick_usecs = _tick_usecs
	_tick_usecs = PackedInt32Array()
	profiler.lap("view_loot")
	_update_hud()
	pointers.step(delta)
	_hud.minimap().follow(
		player.position,
		player.aim,
		not _ended and (intro == null or not intro.holding()),
	)
	if lessons != null and not _ended and (intro == null or not intro.holding()):
		lessons.step(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not _ended and not get_tree().paused:
		open_pause_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and _ended:
		leave()
	elif event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("map") and not _ended:
		_next_map_view()
	elif DevTools.on:
		_dev_input(event)


func _dev_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_test_level"):
		if driven:
			switch_requested.emit(not generated)
		else:
			_restart_with(not generated)
	elif event.is_action_pressed("debug_quest_item") and not _ended:
		loot.haul.add_item(DEV_QUEST_ITEM, 1)
		_hud.show_message("DEV: FLIGHT RECORDER ADDED (BOUNTY ITEM)", 1.5)
	elif event.is_action_pressed("debug_scorpion") and not _ended:
		if not scorpion.call_in():
			_hud.show_message("DEV: IT IS HERE ALREADY", 1.5)
	elif event.is_action_pressed("debug_empty_stash"):
		Session.stash.clear()
		_hud.show_message("DEV: STASH EMPTIED", 1.5)
	elif event.is_action_pressed("debug_more_enemies"):
		debug_population = mini(debug_population + POPULATION_STEP, MAX_ENEMIES)
	elif event.is_action_pressed("debug_cycle_weapon"):
		cycle_weapon()
	elif event.is_action_pressed("debug_fewer_enemies"):
		debug_population = maxi(debug_population - POPULATION_STEP, 0)


func _build_swarm() -> void:
	swarm = SwarmSim.new(GameData.enemy(CREATURES[0]), MAX_ENEMIES, grid.size_pixels())
	swarm.variant_seed = rng_seed
	swarm.gait = SwarmGait.new(MAX_ENEMIES, rng_seed)
	_type_of[CREATURES[0]] = 0
	var textures: Array[Texture2D] = [_creature_texture(CREATURES[0])]
	for id: String in CREATURES.slice(1):
		_type_of[id] = swarm.add_type(GameData.enemy(id))
		textures.append(_creature_texture(id))
	var difficulty: DifficultyDef = _difficulty()
	swarm.health_scale = difficulty.toughness
	if difficulty.elite_share > 0.0 or difficulty.nest_pack > 0:
		_add_elites(textures, difficulty.elite_brutes)
	_add_captain(textures, difficulty)
	_make_prize(textures)
	_make_machines()
	_swarm_view.setup(swarm, textures, MAX_ENEMIES)


func _build_things() -> void:
	projectiles = ProjectileSim.new(MAX_PROJECTILES)
	rig = GunRig.new(projectiles, rng_seed)
	player.rig = rig
	machines.name_sources(projectiles)
	shots = EnemyShotSim.new(MAX_ENEMY_SHOTS)
	_enemy_shot_view.setup(MAX_ENEMY_SHOTS)
	director = CreatureDirector.new(swarm, grid, raid_def, _type_of, rng_seed)
	_make_greenery()
	bulkheads = Bulkheads.new(grid, raid_def, layout.bulkheads)
	containers = Containers.new(grid, layout.container_cells, _container_defs())
	for problem: String in containers.problems:
		push_warning("containers: " + problem)
	vending = Vending.new(grid, layout.vending_cells, _vending_defs())
	for problem: String in vending.problems:
		push_warning("vending: " + problem)
	bit_doors = BitDoors.new(grid, layout.bit_doors, Session.level_content().gen.bit_door_price)


func _build_rules() -> void:
	var difficulty: DifficultyDef = _difficulty()
	run = RaidRun.new(
		raid_def,
		layout.pods,
		rng_seed,
		difficulty,
		layout.pod_facings,
		level.hulk.air_seconds if level != null else 0.0,
	)
	waves = HordeWaves.new(GameData.waves(), rng_seed)
	troop = ShooterTroop.new(GameData.patterns(), rng_seed + 3)
	waves.troop = troop
	hunters = HunterCall.new(raid_def)
	_settle_stalker(difficulty)


func _build_fields() -> void:
	fields = FieldPair.new(grid, raid_def.field_box())
	fields.build_now(RoomGrid.world_to_cell(layout.player_start))
	scorpion = RaidScorpion.new(self, rng_seed + 16)
	scorpion.scorpion.rest_scale = _difficulty().hunt_rest


func _settle_stalker(difficulty: DifficultyDef) -> void:
	var odds: float = StalkerCall.odds_on(
		GameData.scorpion(),
		difficulty,
		level.hulk.called_by if level != null else "",
		run_kit.extracted if run_kit != null else 0,
	)
	stalker = StalkerCall.new(GameData.scorpion(), odds, rng_seed)


## The hulk's difficulty; a plain one on the test level.
func _difficulty() -> DifficultyDef:
	if difficulty_override != null:
		return difficulty_override
	return level.hulk.difficulty if level != null else DifficultyDef.new()


## Elites are swarm types of their own (their own draw), so the per-enemy
## work does not change.
func _add_elites(textures: Array[Texture2D], brutes: bool) -> void:
	for id: String in ELITE_KINDS + ([ELITE_BRUTE] if brutes else []):
		var def: EnemyDef = EnemyDef.elite_of(GameData.enemy(id), raid_def)
		_type_of[def.id] = swarm.add_type(def)
		textures.append(_creature_texture(id))


## The captain is a swarm type of its own too.
func _add_captain(textures: Array[Texture2D], difficulty: DifficultyDef) -> void:
	var base: EnemyDef = GameData.enemy(difficulty.captain)
	var size: float = GameData.waves().captain_size
	_type_of[Captain.ID] = swarm.add_type(Captain.def_of(base, difficulty.captain_health, size))
	textures.append(_creature_texture(base.id))


## The prize this hulk holds, and the creatures only it needs.
func _make_prize(textures: Array[Texture2D]) -> void:
	var id: String = level.hulk_prize() if level != null else prize_override
	var rules: PrizeRules = Session.level_content().prizes
	if not rules.prizes.has(id):
		return
	var gates: Array[Vector2i] = []
	if level != null:
		gates = level.prize_gates
	var cell: Vector2i = level.prize_cell if level != null else prize_cell_override
	prize = RaidPrize.new(rules.prizes[id], rules.reach, cell, gates)
	prize.block(grid)
	for def: EnemyDef in prize.extra_creatures(raid_def, _type_of.keys()):
		_type_of[def.id] = swarm.add_type(def)
		textures.append(_creature_texture("heart" if def.id == RaidPrize.HEART_ID else def.base_id))


## Before the flow fields, which know the coils as walls from the start.
func _make_machines() -> void:
	var sites: Array[MachineSite] = level.machines if level != null else machine_override
	machines = RaidMachines.new(sites, Session.level_content().machines)
	machines.block(grid)


## Once the shots, the machines and the creatures are there to cut it.
func _make_greenery() -> void:
	var cells: Array[Vector2i] = level.plants if level != null else plants_override
	greenery = Greenery.new()
	greenery.plants = RaidPlants.new(GameData.plants(), cells, rng_seed + 21)
	greenery.seeds = director.seeder
	greenery.seeds.plants = greenery.plants
	greenery.vines = prize.vines if prize != null else null
	projectiles.greenery = greenery
	machines.greenery = greenery


## The swarm type for a new `creature`: now and then its elite.
func _roll_type(creature: String) -> int:
	var share: float = run.difficulty.elite_share
	if share > 0.0 and _rng.randf() < share:
		return _type_of.get(EnemyDef.elite_id(creature), _type_of[creature])
	return _type_of[creature]


func _vending_defs() -> Dictionary:
	var defs: Dictionary = { }
	for id: String in layout.used_vending_ids():
		defs[id] = GameData.vending(id)
	return defs


func _container_defs() -> Dictionary:
	var defs: Dictionary = { }
	for id: String in layout.used_container_ids():
		defs[id] = GameData.container(id)
	return defs


## Starts from the launched kit instead of player.json (Stage 5 step 3).
func _apply_run_kit() -> void:
	if run_kit == null:
		return
	_apply_upgrades(run_kit.upgrades)
	for slot: int in Armament.SLOTS:
		_arm(slot)
	player.armament.reset()
	player.refresh_status()
	consumables.stims = 0
	consumables.grenades = 0
	consumables.add_stims(run_kit.stims)
	consumables.add_grenades(run_kit.grenades)


## Slot `slot`'s gun and its pair, each with its own mods worked in.
func _arm(slot: int) -> void:
	var own: PodSlot = run_kit.guns[slot]
	if own != null:
		var off: WeaponDef = ModRules.built(own.off_hand, loot.catalog)
		player.armament.set_weapon(slot, ModRules.built(own, loot.catalog), off)
		return
	var id: String = run_kit.weapon_ids[slot]
	player.armament.set_weapon(slot, GameData.weapon(id) if not id.is_empty() else null)


## Permanent upgrades (Draft 51), put on the raid's running values and never
## on its defs, which F3 writes back to disk.
func _apply_upgrades(upgrades: Upgrades) -> void:
	if upgrades == null:
		return
	player.state.set_upgrades(upgrades)
	consumables.max_stims += upgrades.count("stim_cap")
	kit.heal_scale = 1.0 + upgrades.total("stim_heal")
	loot.magnet_bonus += upgrades.total("magnet")
	run.oxygen.enlarge(upgrades.total("oxygen"))


## The worn gear's steady effects. Those it shares with the buffs (damage,
## fire rate, magnet, health, oxygen) are added in _buffed.
func _put_on_gear() -> void:
	var worn: Array[PodSlot] = run_kit.gear if run_kit != null else Profile.bare()
	gear = RaidGear.new(GearStats.of(worn, loot.catalog), loot.catalog.gear)
	kit.heal_scale += gear.stats.total("stim")
	kit.blast_scale = 1.0 + gear.stats.total("grenade")
	loot.bits_scale = 1.0 + gear.stats.total("bits")
	player.state.dash_scale = 1.0 + gear.stats.total("dash")
	player.state.charge_seconds = gear.stats.total("charge")
	player.breaks = _charge_through
	gear_effects = GearEffects.new(gear)
	gear_effects.barrel.grid = grid
	gear_effects.put_on(player.melee, swarm.status)
	player.melee.damage_scale = gear.slash_scale()


## A charge broke the crate at `at`. False if there is none.
func _charge_through(at: Vector2) -> bool:
	return containers.damage(
		containers.index_at(RoomGrid.world_to_cell(at)),
		RaidScorpion.CRUSH_DAMAGE,
		player.state.dash_direction,
	)


## The machines' beat: what they do to the swarm, and to you.
func _step_machines(delta: float) -> void:
	machines.step(delta, swarm, grid, projectiles, shots, player.position, _screen_rect())
	for k: int in machines.hurts.size():
		_hurt(machines.hurts[k], machines.hurt_by[k])
	if machines.shove != Vector2.ZERO:
		player.shove = machines.shove
	for k: int in machines.cues.size():
		CueBus.play(machines.cues[k], machines.cue_at[k])
	machines.clear_events()


## What grows: sleepers that woke burst out of it, and its cues.
func _step_greenery(delta: float) -> void:
	greenery.plants.wake(swarm.woke)
	greenery.plants.step(delta, swarm, player.position)
	if not swarm.members("seed").is_empty():
		greenery.seeds.room = run.stream_room(swarm.awake_count())
	for at: Vector2 in greenery.plants.burst_at:
		CueBus.play(&"plant_cut", at)
	for at: Vector2 in greenery.plants.rustle_at:
		CueBus.play(&"plant_rustle", at)
	_scraps.burst(greenery.plants.burst_at)
	greenery.plants.clear_events()
	if greenery.vines == null:
		return
	for at: Vector2 in greenery.vines.cut_at:
		CueBus.play(&"vine_cut", at)
	for at: Vector2 in greenery.vines.opened_at:
		CueBus.play(&"vine_open", at)
	_scraps.burst(greenery.vines.cut_at + greenery.vines.opened_at)
	greenery.vines.clear_events()


func _sync_plants(delta: float) -> void:
	var plants: RaidPlants = greenery.plants
	_plants_view.sync(delta, plants.cut, plants.grew)
	_stubs_view.sync(delta, plants.cut, plants.grew)
	plants.cut.clear()
	plants.grew = false


## The implants that wait for something: the adrenal gland's second after a
## dash and the static nerve's shock.
func _step_gear(delta: float) -> void:
	if gear.tick(delta, player.state.is_dashing()):
		projectiles.damage_scale = _damage_scale()
		if gear.damage_bonus() > 0.0:
			CueBus.play(&"adrenal_rush", player.position)
	player.melee.damage_scale = gear.slash_scale()
	if not player.state.is_dead():
		gear_effects.step(delta, rig, swarm, player.position, player.state)
	if gear.shock_due <= 0.0:
		return
	var reach: float = gear.rules.nerve_radius
	Blasts.explode_at(swarm, player.position, reach, gear.shock_due, 0.0, player.position, 0.0)
	rig.fx.ring(player.position, reach, STATIC)
	CueBus.play(&"static_shock", player.position)
	gear.shock_due = 0.0


func _damage_scale() -> float:
	return 1.0 + _buffed("damage") + gear.damage_bonus() + picks.effects.rage_bonus()


## Draft 50: the run's buffs (the kit's, if it brought any) and the power-ups
## that elites and nests drop, drawn over the loot.
func _setup_buffs() -> void:
	if run_kit != null and run_kit.buffs != null:
		buffs = run_kit.buffs
	else:
		buffs = RunBuffs.new(GameData.buffs(), raid_def.buff_slots, raid_def.buff_max_stacks)
	if run_kit != null:
		run_kit.buffs = buffs
	buff_pickups = BuffPickups.new()
	buff_pickups.name = "PowerUps"
	add_child(buff_pickups)
	move_child(buff_pickups, _loot_layer.get_index() + 1)
	buff_pickups.setup(raid_def, buffs, rng_seed)
	buff_pickups.dropping = drop_buffs
	buff_pickups.taken.connect(_on_buff_taken)
	_setup_picks()
	refresh_buffs()


func _setup_picks() -> void:
	picks = RaidPicks.new(GameData.picks(), rng_seed + 5)
	picks.offering = drop_buffs
	picks.taken.connect(_on_pick_taken)
	var view := PickView.new()
	view.name = "Picks"
	view.offer = picks.offer
	view.player = player
	add_child(view)
	move_child(view, buff_pickups.get_index() + 1)


func _on_pick_taken(pick: PickDef) -> void:
	player.melee.cut_bonus = picks.effects.cut_bonus()
	_hud.show_picks(picks.held)


## The picked power-ups at work: after the guns, before their blasts land.
func _step_picks(delta: float) -> void:
	if player.state.is_dead():
		return
	picks.step(delta, player.position)
	var fx: PickEffects = picks.effects
	var health: float = player.state.health / player.state.max_health()
	var dashing: bool = player.state.is_dashing()
	fx.step(rig, swarm, grid, player.position, dashing, loot.haul.bits, health)
	player.drink(fx.take_health())
	if fx.changed:
		refresh_buffs()
		if fx.raging:
			_hud.show_message("NOTHING TO LOSE", 1.2)


## Its row on the HUD lights up; nothing is written over the fight (Draft 101).
func _on_buff_taken(_id: String, _result: RunBuffs.Added) -> void:
	refresh_buffs()


## Sets every buffed stat from the buffs held (D3: each lasts the raid). A
## health buff heals what it adds; an oxygen buff enlarges the tank once (a
## replaced one keeps the air it gave).
func refresh_buffs() -> void:
	projectiles.damage_scale = _damage_scale()
	player.armament.fire_rate_scale = 1.0 + _buffed("fire_rate") + picks.effects.rage_bonus() * 0.5
	player.state.speed_scale = 1.0 + _buffed("move_speed")
	var magnet: float = loot.rules.magnet_radius * _buffed("magnet")
	loot.magnet_bonus += magnet - _buff_magnet
	_buff_magnet = magnet
	var gained: float = _buffed("max_health") - player.state.bonus_health
	player.state.bonus_health += gained
	player.state.health = clampf(
		player.state.health + maxf(gained, 0.0),
		0.0,
		player.state.max_health(),
	)
	var air: float = _buffed("oxygen")
	if air > _buff_air:
		run.oxygen.enlarge(air - _buff_air)
		_buff_air = air
	_hud.show_buffs(buffs)
	var bought: RunBuffs = _start_buffs()
	_hud.set_start_buffs(bought.labels() if bought != null else PackedStringArray())
	player.refresh_status()


## The run-start buffs bought at the cannon (null with none).
func _start_buffs() -> RunBuffs:
	return run_kit.start_buffs if run_kit != null else null


## The bonus to `stat` from the buffs found, the ones bought and gear.
func _buffed(stat: String) -> float:
	var bought: RunBuffs = _start_buffs()
	var worn: float = gear.stats.total(stat)
	return buffs.total(stat) + worn + (bought.total(stat) if bought != null else 0.0)


## Opens on the insertion (D8, Draft 35): the ship crashing into the wall at
## the dock, the fade and the jump out.
func _start_insertion() -> void:
	intro = InsertionIntro.new()
	intro.name = "Insertion"
	add_child(intro)
	move_child(intro, player.get_index())
	intro.setup(player, layout.player_start, grid, rng_seed)


## What is left of the kit now: [stims, grenades].
func kit_left() -> PackedInt32Array:
	return PackedInt32Array([consumables.stims, consumables.grenades])


func _setup_loot() -> void:
	loot = RaidLoot.new(Session.catalog(), GameData.loot_rules(), rng_seed)
	loot.exclude_owned(Session.stash)
	loot.track(
		TrackList.of(Session.profile, Session.catalog(), Session.progression()),
		Session.stash,
	)


## What cannot drop in this raid.
func _limit_loot() -> void:
	loot.exclude_learned(BenchRules.known_ids(Session.profile, Session.catalog()))
	if run_kit == null or run_kit.upgrades == null or not run_kit.upgrades.has("flesh_blueprints"):
		loot.exclude_flesh(
			func(gun: String) -> bool:
				return loot.catalog.gun(gun).flesh,
		)
	if _tracker() != null:
		loot.allow_wanted(_tracker())
	loot.limit_to(run.difficulty)


func _setup_parts() -> void:
	parts = PartDrops.new(
		Session.rituals(),
		loot.catalog,
		run.difficulty,
		run_kit.ritual_level if run_kit != null else 0,
		run_kit.part_misses if run_kit != null else 0,
		rng_seed,
		run_kit != null and run_kit.sure_parts,
	)


## What you brought and wear, and the views of supplies and vending machines.
func _setup_kit() -> void:
	kit = RaidKit.new(GameData.kit(), player.state.def)
	consumables = kit.consumables
	_apply_run_kit()
	_put_on_gear()
	_add_barrel_view()
	player.kit = kit
	_effects.grenade_radius = kit.grenade_radius()
	var grenade_view := GrenadeView.new()
	grenade_view.name = "Grenades"
	add_child(grenade_view)
	move_child(grenade_view, _effects.get_index())
	grenade_view.grenades = kit.grenades
	_vending_view = VendingView.new()
	_vending_view.name = "Vending"
	add_child(_vending_view)
	move_child(_vending_view, _container_view.get_index() + 1)
	_vending_view.tops = _prop_tops
	_vending_view.setup(vending)
	loot.consumables = consumables
	_loot_layer.setup(loot, _hud)


static func _creature_texture(id: String) -> Texture2D:
	return load(CREATURE_ART % id)


## Puts the planned floor (FloorPlan) on its layers: gaps keep the
## placeholder gap tile, every other cell has its biome's front-facing tile
## (Draft 47) with the Flesh growth on a layer above.
func _paint_floor() -> void:
	_floor.tile_map_data = _floor_plan.gaps
	_gap_cover.tile_map_data = _floor_plan.gaps
	var tile_set: TileSet = _floor_plan.painter.tile_set()
	hulk_tiles = _tile_layer("HulkTiles", tile_set, _floor.get_index() + 1)
	hulk_growth = _tile_layer("HulkGrowth", tile_set, hulk_tiles.get_index() + 1)
	hulk_tiles.tile_map_data = _floor_plan.tiles
	hulk_growth.tile_map_data = _floor_plan.growth
	var gap_view := GapView.new()
	gap_view.name = "Gaps"
	add_child(gap_view)
	move_child(gap_view, _gap_cover.get_index() + 1)
	gap_view.setup(grid, _is_water)
	var water := WaterView.new()
	water.name = "Water"
	add_child(water)
	move_child(water, gap_view.get_index())
	water.setup(grid, _is_water)


## The biome id a cell's tiles come from (props take their sheet from it).
func _biome_of_cell(cell: Vector2i) -> String:
	return _floor_plan.biome_id_at(cell)


## The Biodome's gaps are pools.
func _is_water(cell: Vector2i) -> bool:
	return _biome_of_cell(cell) == "biodome"


## The part family of the biome at a spot (BiomeParts); "" if it has none.
func _family_at(at: Vector2) -> String:
	var id: String = _biome_of_cell(RoomGrid.world_to_cell(at))
	var biome: BiomeDef = Session.level_content().biomes.get(id)
	return biome.family if biome != null else ""


func _tile_layer(layer_name: String, tile_set: TileSet, index: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	add_child(layer)
	move_child(layer, index)
	return layer


## Each 'K' start gets a sleeping pack in formation, patrolling to its 'k'.
## On harder hulks a big creature leads it (two, after the Second Deepening)
## and the rest stand clear of it.
func _place_packs() -> void:
	var type: int = _type_of.get(raid_def.pack_creature, 0)
	var head: int = _type_of.get(run.difficulty.pack_leader, type)
	var radius: float = maxf(swarm.def_of_type(type).radius, swarm.def_of_type(head).radius)
	var heads: int = run.difficulty.pack_leaders
	var next: int = head if heads > 1 else type
	var apart: float = swarm.def_of_type(next).radius + swarm.def_of_type(head).radius
	var spread: float = maxf(RoomGrid.TILE, apart / PACK_FORMATION[1].x)
	for start: Vector2 in layout.pack_starts:
		var ids := PackedInt32Array()
		var offsets := PackedVector2Array()
		for k: int in mini(raid_def.pack_size, PACK_FORMATION.size()):
			var offset: Vector2 = PACK_FORMATION[k] * spread
			var i: int = swarm.spawn(start + offset, head if k < heads else type, false)
			if i >= 0:
				ids.append(swarm.ids[i])
				offsets.append(offset)
		director.packs.add_route(
			ids,
			offsets,
			PatrolRoute.find(grid, start, layout.waypoint_for(start), radius),
		)
	swarm.reindex()


func _place_sleepers() -> void:
	for k: int in layout.enemy_positions.size():
		var id: String = layout.enemy_ids[k]
		if not _type_of.has(id):
			push_error("test level places unknown creature '%s'" % id)
			continue
		var i: int = swarm.spawn(layout.enemy_positions[k], _roll_type(id), false)
		if i >= 0 and not swarm.def_of(i).is_anchored():
			swarm.idles[i] = 1
	swarm.reindex()


func _setup_feel() -> void:
	feel = GameData.feel()
	player.set_feel(feel)
	_hud.set_feel(feel)
	_effects.feel = feel
	var marked: ShotPattern = troop.def.pattern("marked_blast")
	if marked != null:
		_effects.marked_radius = marked.radius
	_effects.set_lifetime(&"spitter_windup", swarm.def_of_type(_type_of["spitter"]).windup)
	_effects.blast_radius = swarm.def_of_type(_type_of["bloater"]).burst_radius


## A few rows of the blood's mask; comes round again until it is done.
func _mask_gore() -> void:
	if _gore_mask == null:
		_gore_mask = GORE_STAINS.blank_mask(grid)
	GORE_STAINS.mask_rows(_gore_mask, grid, _stands_on_floor, _masked, _masked + MASK_ROWS)
	_masked += MASK_ROWS
	if _masked < grid.height:
		_to_build.push_front(_mask_gore)


func _setup_gore() -> void:
	gore = GoreSim.new(feel, MAX_DROPLETS, MAX_STAINS, rng_seed)
	gore.grid = grid
	_gore_stains.setup(grid.size_pixels(), ImageTexture.create_from_image(_gore_mask))
	_gore_mask = null
	_gore_droplets.setup(MAX_DROPLETS)
	var gib_textures: Array[Texture2D] = []
	for t: int in swarm.type_count():
		var def: EnemyDef = swarm.def_of_type(t)
		gib_textures.append(GibView.pieces_of(def.kill_id()))
		gore.source_sizes.append(GoreSplats.size_for(def.radius))
		gore.source_milk.append(1 if def.milk else 0)
	for def: ContainerDef in containers.kinds():
		gib_textures.append(_gib_texture(def))
	_gibs.textures = gib_textures
	_gore_stains.gib_textures = gib_textures


## Crates, machines and bulkheads: solid, but there is floor under them.
func _stands_on_floor(cell: Vector2i) -> bool:
	return (
		containers.index_at(cell) >= 0 or bulkheads.index_at(cell) >= 0
		or layout.vending_cells.has(cell) or machines.solid_at(cell).has_area()
	)


## A container's debris texture: its row of pieces, its sprite, or its intact
## region in the hulk's first biome's colours.
func _gib_texture(def: ContainerDef) -> Texture2D:
	var biome: String = _floor_plan.ids[0]
	var texture: Texture2D = load(def.sprite_for(biome))
	if def.sprite_region.is_empty():
		return texture
	var region := AtlasTexture.new()
	region.atlas = texture
	region.region = def.region(false, 0, texture.get_size())
	if not def.pieces.is_empty():
		region.region = Rect2(def.pieces[0], def.pieces[1], def.pieces[2], def.pieces[3])
	return region


func _add_tuning_sources() -> void:
	tuning.add_source("Raid", "raid.json", raid_def, RaidDef.SCHEMA)
	tuning.add_source("Waves", "waves.json", waves.def, WaveDef.SCHEMA)
	tuning.add_source("Patterns", "patterns.json", troop.def, PatternDef.SCHEMA)
	tuning.add_source("Scorpion", "scorpion.json", scorpion.scorpion.def, ScorpionDef.SCHEMA)
	tuning.add_source("Picks", "picks.json", picks.rules, PickRules.SCHEMA)
	tuning.add_source("Feel", "feel.json", feel, FeelDef.SCHEMA)
	tuning.add_source("Loot", "loot_rules.json", loot.rules, LootRulesDef.SCHEMA)
	tuning.add_source("Pod", "pod.json", pod_def, PodDef.SCHEMA)
	tuning.add_source("Mothership", "mothership.json", mothership_def, MothershipDef.SCHEMA)
	tuning.add_source("Generator", "generator.json", Session.level_content().gen, GenDef.SCHEMA)
	tuning.add_source("Player", "player.json", player.state.def, PlayerDef.SCHEMA)
	for def: MachineDef in Session.level_content().machines.values():
		tuning.add_source(def.name, "machines/%s.json" % def.id, def, MachineDef.SCHEMA)
	for id: String in CREATURES:
		var def: EnemyDef = swarm.def_of_type(_type_of[id])
		tuning.add_source(id.capitalize(), "enemies/%s.json" % id, def, EnemyDef.SCHEMA)
	for weapon: WeaponDef in _dev_guns():
		tuning.add_source(
			weapon.display_name,
			"weapons/%s.json" % weapon.id,
			weapon,
			WeaponDef.SCHEMA,
		)
	tuning.value_changed.connect(_on_tuned)
	tuning.add_source(
		"Slash",
		"melee/%s.json" % player.melee.def.id,
		player.melee.def,
		MeleeDef.SCHEMA,
	)


## The guns F3 tunes and F4 cycles, loaded the first time either is used.
func _dev_guns() -> Array[WeaponDef]:
	if _dev_weapons.is_empty():
		for id: String in DEV_WEAPONS:
			_dev_weapons.append(_carried_or_fresh(id))
	return _dev_weapons


## A gun's feeding stages and splinters are copies: make them again.
func _on_tuned(_source: String, _field: String, _value: float) -> void:
	for weapon: WeaponDef in _dev_weapons:
		weapon.refresh()
	for machine: MachineRun in machines.machines:
		machine.refresh()


## The weapon def in use if it is carried with no mods, so F3 edits reach it (a
## modded copy's numbers must never be written back to the gun's file).
func _carried_or_fresh(id: String) -> WeaponDef:
	for slot: int in Armament.SLOTS:
		var weapon: WeaponDef = player.armament.weapon_in(slot)
		if weapon != null and weapon.id == id and weapon.source_key.is_empty():
			return weapon
	return GameData.weapon(id)


## Once you are in: what the hulk is infested with (Draft 68).
func _greet() -> void:
	_greeted = true
	var id: String = level.hulk.infestation if level != null else ""
	var kind: InfestationDef = Session.level_content().infestations.kinds.get(id)
	if kind == null:
		return
	_hud.show_message("INFESTED: %s" % kind.name.to_upper(), 3.0)
	CueBus.play(&"infested", player.position)


## The Heart's fight, and the prize's cues.
func _step_prize(delta: float) -> void:
	if prize == null:
		return
	var was_shut: bool = prize.is_shut
	prize.step(delta, run, swarm, grid, loot)
	if was_shut and not prize.is_shut:
		_hud.show_message("THE WAYS OUT OPEN", 2.0)
	for k: int in prize.cues.size():
		CueBus.play(prize.cues[k], prize.cue_at[k])
	prize.clear_cues()


func _prize_in_reach() -> bool:
	if prize == null or _ended or player.state.is_dead():
		return false
	return prize.in_reach(player.position)


## Takes the prize, or opens its next cell. False if nothing happened.
func take_prize() -> bool:
	if prize == null or not prize.take(run, swarm, _type_of, loot):
		return false
	_gloom.target = prize.def.dark
	_hud.show_message(prize.def.warning, 2.5)
	return true


## F (Draft 29: the one interact key): a machine in reach buys (held, in
## _tick_vending), else a shut bit door in reach opens, else a life pod in
## reach is set off, else the prize is taken, else the nearest bulkhead in
## reach toggles.
func _interact() -> void:
	if _vending_in_reach() >= 0:
		return
	if _bit_door_in_reach() >= 0:
		open_bit_door(_bit_door_in_reach())
	elif _pod_in_reach() != PodSet.NONE:
		run.start_pod(_pod_in_reach())
	elif _prize_in_reach():
		take_prize()
	elif not _ended and not player.state.is_dead():
		_toggle_requested = true


## The bulkhead showing the F prompt: the nearest in reach, unless a machine
## a bit door or a life pod takes F first.
func _bulkhead_in_reach() -> int:
	if _vending_in_reach() >= 0 or _bit_door_in_reach() >= 0 or _pod_in_reach() >= 0:
		return -1
	if _prize_in_reach():
		return -1
	return bulkheads.nearest(player.position, raid_def.bulkhead_reach)


## Low-health heartbeat (Draft 29), at the player.
func _on_heartbeat() -> void:
	CueBus.play(&"low_health_heartbeat", player.position)


func _connect_player() -> void:
	player.health_changed.connect(_hud.set_health)
	_hud.connect("heartbeat", _on_heartbeat)
	player.weapon_changed.connect(_hud.set_weapon)
	_hud.set_callouts($Callouts)
	player.died.connect(_on_player_died)
	player.meleed.connect(_on_player_meleed)


func _enter_tree() -> void:
	CueBus.cue.connect(_on_cue)


func _exit_tree() -> void:
	CueBus.cue.disconnect(_on_cue)


## The camera is never clamped to the map; past the edge is open space.
func _setup_space() -> void:
	SpaceBackdrop.attach(self, player.camera, Rect2(Vector2.ZERO, grid.size_pixels()))


func _tick_bulkheads() -> void:
	if _toggle_requested:
		_toggle_requested = false
		bulkheads.toggle_nearest(player.position, swarm, player.position, player.state.def.radius)
	if bit_doors.changed:
		pointers.guide.forget()
	if bulkheads.changed or bit_doors.changed:
		_show_shut_doors()
	if bulkheads.changed or containers.changed or bit_doors.changed:
		bulkheads.changed = false
		containers.changed = false
		bit_doors.changed = false
		fields.invalidate()


func _step_enemies(delta: float) -> void:
	swarm.agro_radius = raid_def.agro_radius * run.agro_scale()
	swarm.chain_radius = raid_def.wake_chain_radius
	swarm.chain_delay = raid_def.wake_chain_delay
	swarm.half_rate_outside = true
	swarm.full_rate_rect = _screen_rect().grow(FULL_RATE_MARGIN)
	var radius: float = player.state.def.radius
	var dashing: bool = player.state.is_dashing()
	director.ranged.drilled = troop.ids
	var pull: Vector2 = director.think(
		delta,
		player.position,
		radius,
		dashing,
		shots,
		_screen_rect(),
	)
	troop.tick(delta, swarm, grid, player.position, shots)
	profiler.lap("sim_behaviours")
	if pull != Vector2.ZERO and not player.state.is_dead():
		player.position = GridMover.move_player(grid, player.position, pull, radius)
	scorpion.step(delta)
	swarm.noise_radius = _gunfire_noise()
	_hurt(swarm.step(delta, grid, fields.ground, player.position, radius, fields.air), "swarm")
	hunters.tick(delta, swarm, player.position, _screen_rect(), run.threat, fields.ground)
	_apply_bashes()
	profiler.lap("sim_swarm")
	var cut: PackedVector2Array = player.cut_bullets(shots)
	if not cut.is_empty():
		run.threat.stir()
		picks.effects.send_back(cut, player.aim, rig, swarm)
		gear_effects.send_back(cut, player.aim, rig)
	_hurt(shots.step(delta, grid, player.position, radius), "spitter")
	_hurt(troop.marks.step(delta, player.position), "marked")
	profiler.lap("sim_enemy_shots")


## Bulkhead bashes and container smashes from this step, then cleared (each
## lands once; the bash list once went uncleared and every bash repeated).
func _apply_bashes() -> void:
	for k: int in swarm.bash_cells.size():
		bulkheads.damage(bulkheads.index_at(swarm.bash_cells[k]), swarm.bash_damage[k])
	swarm.bash_cells.clear()
	swarm.bash_damage.clear()
	for k: int in swarm.smash_cells.size():
		containers.damage(containers.index_at(swarm.smash_cells[k]), swarm.smash_damage[k])
	swarm.smash_cells.clear()
	swarm.smash_damage.clear()


## The noise of the shot fired since the last tick (Draft 28), or 0.
func _gunfire_noise() -> float:
	var fired: WeaponDef = player.armament.last_fired
	player.armament.last_fired = null
	return fired.noise if fired != null else 0.0


## Brutes smash intact containers (Draft 28).
func _wire_swarm() -> void:
	swarm.smashable = func(cell: Vector2i) -> bool:
		var k: int = containers.index_at(cell)
		return k >= 0 and not containers.is_broken(k)


## Health to get up with after a killing blow (the spare heart), or 0.
func _last_chance(cause: String) -> float:
	return gear.spend_heart(cause)


func _hurt(amount: float, cause: String) -> void:
	if amount <= 0.0 or invulnerable or player.state.is_dead():
		return
	_last_hurt = cause
	if cause == "oxygen":
		CueBus.play(&"oxygen_damage", player.position)
	var taken: float = player.take_hit(gear.soften(amount, cause), cause == "swarm", cause)
	_tally.took(taken, cause)
	if taken > 0.0 and not player.state.is_dead():
		gear.on_hurt(cause)
	if gear.just_revived:
		gear.just_revived = false
		_hud.show_message("SPARE HEART", 2.0)
		CueBus.play(&"spare_heart", player.position)


func hurt_player(amount: float, cause: String) -> void:
	_hurt(amount, cause)


## Freezes the game for a moment and shakes the camera (0 to 1).
func jolt(seconds: float, amount: float) -> void:
	_hitstop.request(seconds, 0.0)
	if amount > 0.0:
		player.camera.shake.add(amount)


func screen_rect() -> Rect2:
	return _screen_rect()


## A spot off screen that something can walk here from, or INF.
func off_screen_spot() -> Vector2:
	return run.spawner.pick_cell(grid, fields.ground, _screen_cells(), run.pods.positions)


## The visible screen in cells (centred on the camera).
func _screen_cells() -> Rect2i:
	var centre: Vector2 = player.camera.get_screen_center_position()
	var top_left: Vector2i = RoomGrid.world_to_cell(centre - HALF_SCREEN)
	return Rect2i(top_left, RoomGrid.world_to_cell(centre + HALF_SCREEN) - top_left + Vector2i.ONE)


func _screen_rect() -> Rect2:
	return Rect2(player.camera.get_screen_center_position() - HALF_SCREEN, HALF_SCREEN * 2.0)


## The stream, or the horde once a life pod is set off; thinner while the Scorpion hunts.
func _spawn_arrivals(elapsed: float) -> void:
	var delta: float = elapsed * scorpion.scorpion.horde_share()
	_spawn_called_waves(delta)
	if not arrivals:
		return
	_spawn_wave(delta)
	var due: int = run.spawns_due(delta, swarm.awake_count() + waves.coming())
	if due <= 0:
		return
	var ids := PackedStringArray()
	for k: int in due:
		ids.append(_roll_arrival())
	_spawn_off_screen(ids)


func _roll_arrival() -> String:
	var tough: bool = _rng.randf() < run.tough_share()
	var mix: Dictionary = run.difficulty.tough_arrivals if tough else run.difficulty.arrivals
	return DifficultyDef.roll_mix(mix, _rng)


## From rank B most of the stream comes as waves instead (Draft 66).
func _spawn_wave(delta: float) -> void:
	var screen: Rect2i = _screen_cells()
	waves.tick(delta, run, swarm, grid, fields.ground, screen)
	for i: int in _land_wave(waves.due, waves.due_shape, screen):
		swarm.gait.enlist(i, waves.due_shape)
	for i: int in _land_wave(waves.beside_due, waves.beside_due_shape, screen):
		swarm.gait.enlist(i, waves.beside_due_shape)
	if waves.captain_due:
		waves.captain_due = false
		_place_captain(screen)
	_emit_wave_cues()
	if troop.due:
		_place_troop(screen)


## The waves howlers called, on top of the rest (Draft 80).
func _spawn_called_waves(delta: float) -> void:
	var screen: Rect2i = _screen_cells()
	for k: int in director.waves_called:
		waves.call_extra(run, swarm, grid, fields.ground, screen)
	director.waves_called = 0
	waves.tick_called(delta, grid, screen)
	for i: int in _land_wave(waves.called_due, waves.called_shape, screen):
		swarm.gait.follow(i, waves.called_shape)
	_warn_of_waves()


## Spawns a body of `shape` at each place (INF: anywhere off screen). Returns
## their indices.
func _land_wave(places: PackedVector2Array, shape: WaveShape, screen: Rect2i) -> PackedInt32Array:
	var landed := PackedInt32Array()
	for place: Vector2 in places:
		var at: Vector2 = place
		if at == Vector2.INF:
			at = run.spawner.pick_cell(grid, fields.ground, screen, run.pods.positions)
		if at == Vector2.INF:
			continue
		var kind: EnemyDef = swarm.def_of_type(_type_of[_roll_arrival()])
		var i: int = swarm.spawn(at, _roll_type(waves.next_body(kind, shape)), true)
		if i >= 0:
			landed.append(i)
	if not landed.is_empty():
		swarm.reindex()
	return landed


## A rank S wave's captain walks in with it, unless the last one still lives.
func _place_captain(screen: Rect2i) -> void:
	if captain.is_alive():
		return
	var at: Vector2 = waves.way_spot(run, grid, fields.ground, screen)
	var i: int = swarm.spawn(at, _type_of[Captain.ID], true) if at != Vector2.INF else -1
	if i < 0:
		return
	swarm.gait.enlist(i, waves.shape)
	swarm.reindex()
	captain.placed(swarm, i)
	CueBus.play(&"captain_comes", player.position + player.position.direction_to(at) * 200.0)


## Killing the captain turns every bullet in the air into bits that fly to you,
## and lays out a pick.
func _step_captain() -> void:
	var fell: Vector2 = captain.fell(swarm)
	captain.follow(swarm)
	if fell == Vector2.INF:
		return
	var bullets: PackedVector2Array = shots.take_all()
	bullets.append_array(troop.marks.positions)
	troop.marks.clear()
	for at: Vector2 in bullets:
		loot.ground.grains.send(at, waves.def.captain_bits)
		rig.fx.ring(at, 9.0, UiStyle.BITS)
	rig.fx.ring(fell, 52.0, UiStyle.BRAND, 0.4)
	CueBus.play(&"captain_dies", fell)
	if picks.offering and picks.lay(player.position, grid):
		_hud.show_message("PICK ONE", 1.5)


## The shooters of a pattern come in together (DESIGN §5, Draft 68).
func _place_troop(screen: Rect2i) -> void:
	var ids := PackedInt32Array()
	for at: Vector2 in waves.troop_spots(run, grid, fields.ground, screen):
		var i: int = swarm.spawn(at, _roll_type(troop.pattern.creature), true)
		if i >= 0:
			ids.append(swarm.ids[i])
			if troop.pattern.kind != "ring":
				swarm.health[i] *= troop.def.toughness
	swarm.reindex()
	troop.placed(ids)


## Arrows and a growl from each side a wave comes from.
func _warn_of_waves() -> void:
	if waves.warned.is_empty():
		return
	_hud.warn_of_wave(waves.warned, waves.def.warn_seconds)
	for at: Vector2 in waves.warned:
		var way: Vector2 = player.position.direction_to(at)
		CueBus.play(&"wave_warning", player.position + way * WARNING_DISTANCE)
	waves.warned.clear()


## The warning, and an outward breath when a wave is over.
func _emit_wave_cues() -> void:
	_warn_of_waves()
	if waves.breath_began:
		CueBus.play(&"wave_breath", player.position)
		if picks.on_breath(player.position, grid):
			_hud.show_message("PICK ONE", 1.5)


## The Scorpion's first hunt, if it is on this hulk. It sees to its own returns.
func _call_stalker() -> void:
	if arrivals and stalker.is_due(run.seconds, run.threat.locked) and scorpion.call_in():
		stalker.came = true


func _top_up_debug() -> void:
	var awake_now: int = swarm.count
	var ids := PackedStringArray()
	for k: int in clampi(debug_population - awake_now, 0, SPAWNS_PER_TICK):
		ids.append(DEBUG_MIX[_rng.randi_range(0, DEBUG_MIX.size() - 1)])
	_spawn_off_screen(ids)


## Spawns these creatures awake, off screen inside the field box.
func _spawn_off_screen(ids: PackedStringArray) -> void:
	if ids.is_empty():
		return
	var screen: Rect2i = _screen_cells()
	for id: String in ids:
		var at: Vector2 = run.spawner.pick_cell(grid, fields.ground, screen, run.pods.positions)
		if at == Vector2.INF:
			continue
		swarm.spawn(at, _roll_type(id), true)
	swarm.reindex()


func _emit_combat_cues() -> void:
	for at: Vector2 in projectiles.enemy_hits:
		CueBus.play(&"enemy_hit", at)
	_shoot_containers()
	var droplets: int = GoreSim.droplet_share(feel, swarm.deaths.size())
	for k: int in swarm.deaths.size():
		var at: Vector2 = swarm.deaths[k]
		var direction: Vector2 = swarm.death_directions[k]
		var def: EnemyDef = swarm.def_of_type(swarm.death_types[k])
		if swarm.death_sources[k] == SwarmSim.BY_THE_STALKER:
			_crushed(k, def, droplets)
			continue
		_air_gained(run.on_kill(def), at)
		CueBus.play(&"enemy_death", at, direction)
		var machine: String = RaidMachines.of_kill(projectiles.guns[swarm.death_sources[k]])
		machines.kills += 0 if machine.is_empty() else 1
		var how: GoreSplats.How = GoreSplats.how_of(
			swarm.death_hows[k],
			projectiles.gun_defs[swarm.death_sources[k]],
		)
		if machine != MachineDef.MAW: # It swallows them whole.
			CueBus.play(&"gore_splat", at, direction)
			gore.burst(at, direction, def.gibs, swarm.death_types[k], droplets, how)
		loot.drop_from(def.loot, at, run.loot_quality(), run.loot_amount())
		_drop_part(def, at)
		if def.is_anchored():
			_wake_a_pack(at)
		buff_pickups.on_kill(def, at)
		_pay_for_kill(def, at, swarm.death_sources[k])
		_count_kill(def, swarm.death_sources[k])
	if mod_kills.pull_reach > 0.0:
		loot.ground.pull_near(mod_kills.pull_at, mod_kills.pull_reach)
		mod_kills.pull_reach = 0.0
	projectiles.clear_hits()
	swarm.clear_deaths()


## One of the swarm the Scorpion killed: its loot is there to take, but it is not your
## kill, so it adds no threat and counts for nothing else.
func _crushed(k: int, def: EnemyDef, droplets: int) -> void:
	var at: Vector2 = swarm.deaths[k]
	CueBus.play(&"gore_splat", at, swarm.death_directions[k])
	gore.burst(at, swarm.death_directions[k], def.gibs, swarm.death_types[k], droplets)
	loot.drop_from(def.loot, at, run.loot_quality(), run.loot_amount())


## Now and then a kill leaves a monster part (Draft 59).
func _drop_part(def: EnemyDef, at: Vector2) -> void:
	var id: String = parts.roll(def, _biome_of_cell(RoomGrid.world_to_cell(at)))
	if not id.is_empty():
		loot.drop_part(id, at)


## After the Fourth Deepening a broken nest is answered (NestWrath).
func _wake_a_pack(at: Vector2) -> void:
	if run.difficulty.nest_pack <= 0:
		return
	var from: Vector2 = NestWrath.answer(
		swarm,
		director.packs,
		_type_of,
		at,
		run.difficulty.nest_pack,
	)
	if from != Vector2.INF:
		_hud.show_message("THE NEST IS ANSWERED", 2.0)
		CueBus.play(&"nest_answered", from)


## What the gun that made the kill adds: a meal, bits or threat (Draft 53).
func _pay_for_kill(def: EnemyDef, at: Vector2, source: int) -> void:
	player.drink(gear.on_kill())
	var gun: WeaponDef = rig.on_kill(source, def)
	if gun == null:
		return
	player.armament.on_kill(gun)
	mod_kills.on_kill(gun, at)
	player.drink(mod_kills.health)
	var bits: int = gun.bonus_bits + mod_kills.bits
	if bits > 0:
		loot.drop_bits(bits, at)
	if mod_kills.jackpot:
		CueBus.play(&"motherlode", at)
	run.threat.add(gun.bonus_threat)


## The cues the guns left this tick (one with no place plays at the player).
func _emit_gun_cues() -> void:
	for k: int in rig.cues.size():
		var at: Vector2 = rig.cue_at[k]
		CueBus.play(rig.cues[k], player.position if at == Vector2.INF else at)
	rig.clear_cues()


func _emit_gear_cues() -> void:
	for k: int in gear_effects.cues.size():
		CueBus.play(gear_effects.cues[k], gear_effects.cue_at[k])
	gear_effects.clear_cues()


## A kill for the quests; one met by it says so at once.
func _count_kill(def: EnemyDef, source: int) -> void:
	var tracker: QuestTracker = _tracker()
	if tracker == null:
		return
	tracker.on_kill(def.kill_id(), run.threat.value, projectiles.guns[source], run.horde_out())
	for quest: SideQuestDef in tracker.reached:
		_hud.show_message("BOUNTY DONE: %s" % quest.name.to_upper(), 2.5)
		CueBus.play(&"quest_progress", player.position)
	tracker.reached.clear()


func _tracker() -> QuestTracker:
	return run_kit.tracker if run_kit != null else null


## Air from a nest (Draft 37): the cue and the callout.
func _air_gained(seconds: float, at: Vector2) -> void:
	if seconds <= 0.0:
		return
	CueBus.play(&"oxygen_gain", at)
	_hud.show_message("+%d S OXYGEN" % roundi(seconds), 1.5)


## Player shots that hit a wall: a container there takes the damage (and
## plays its own cue), plain walls play bullet_wall.
func _shoot_containers() -> void:
	for k: int in projectiles.wall_hits.size():
		var at: Vector2 = projectiles.wall_hits[k]
		var dir: Vector2 = projectiles.wall_hit_directions[k]
		if containers.damage_at(at, projectiles.wall_hit_damage[k], dir) < 0:
			CueBus.play(&"bullet_wall", at)


## F (held or pressed) buys from the machine in reach; each purchase or
## refusal plays its cue at the machine.
func _tick_vending(delta: float) -> void:
	var i: int = -1
	if not _ended and not player.state.is_dead():
		i = vending.in_reach(player.position, raid_def.vend_reach)
	var held: bool = i >= 0 and Input.is_action_pressed("interact")
	if not vending.want_buy(held, delta, raid_def.vend_repeat_delay, raid_def.vend_repeat_interval):
		return
	var def: VendingDef = vending.def_of(i)
	var result: StringName = loot.buy(def.item, def.price)
	CueBus.play(&"vend_buy" if result == RaidLoot.BOUGHT else &"kit_deny", vending.centre(i))
	player.refresh_status()


## Steps grenades in the air; each one bursting hurts enemies, the player
## (if in reach) and containers, with the bloater's blast rules.
func _step_kit(delta: float) -> void:
	kit.step(delta)
	var def: KitDef = kit.def
	for at: Vector2 in kit.grenades.blasts:
		var hurt: float = Blasts.explode_at(
			swarm,
			at,
			kit.grenade_radius(),
			def.grenade_enemy_damage,
			def.grenade_player_damage,
			player.position,
			player.state.def.radius,
		)
		_hurt(hurt, "grenade")
		containers.damage_circle(at, kit.grenade_radius(), def.grenade_container_damage)
		greenery.blast(at, kit.grenade_radius())
		CueBus.play(&"grenade_blast", at)
	kit.grenades.blasts.clear()


## Exploding shots (the RPG) burst like grenades: every enemy in reach
## (shoved out), the player if close enough, and containers.
func _rocket_blasts() -> void:
	for k: int in projectiles.blasts.size():
		var at: Vector2 = projectiles.blasts[k]
		swarm.hit_source = projectiles.blast_sources[k]
		var radius: float = projectiles.blast_radii[k]
		var hurt: float = Blasts.explode_at(
			swarm,
			at,
			radius,
			projectiles.blast_enemy_damage[k],
			projectiles.blast_player_damage[k],
			player.position,
			player.state.def.radius,
			projectiles.blast_guns[k],
		)
		_hurt(hurt, "rocket")
		containers.damage_circle(at, radius, projectiles.blast_container_damage[k])
		greenery.blast(at, radius)
		var cue := StringName(projectiles.blast_cues[k])
		if cue == &"rocket_blast":
			_effects.rocket_radius = radius
		else:
			rig.fx.ring(at, radius, projectiles.blast_colours[k])
		CueBus.play(cue, at)
	swarm.hit_source = 0


## This tick's bloater blasts damage containers they reach.
func _blast_containers() -> void:
	for k: int in director.bursts.size():
		containers.damage_circle(
			director.bursts[k],
			director.burst_radii[k],
			director.burst_damage[k],
		)
		greenery.blast(director.bursts[k], director.burst_radii[k])


func _on_player_meleed(origin: Vector2, facing: Vector2, hits: int) -> void:
	var melee: MeleeAttack = player.melee
	var arc: float = melee.def.arc_degrees
	if containers.damage_arc(origin, facing, melee.reach(), arc, melee.def.container_damage) > 0:
		melee.landed()
	if greenery.slash(origin, facing, melee.reach(), arc) > 0:
		melee.landed()
	player.drink(gear_effects.on_slash(rig, origin, hits, melee.kills))


## Container cues; each one broken bursts its loot table at the rank now, adds
## a little threat and throws debris.
func _open_containers() -> void:
	for k: int in containers.event_ids.size():
		CueBus.play(containers.event_ids[k], containers.event_positions[k])
	for k: int in containers.broken.size():
		var i: int = containers.broken[k]
		var def: ContainerDef = containers.def_of(i)
		var at: Vector2 = containers.centre(i)
		loot.drop_from(def.loot, at, run.loot_quality(), run.loot_amount(), _family_at(at))
		run.on_container_broken()
		if lessons != null:
			lessons.crate_broken()
		gore.debris(at, containers.broken_directions[k], def.debris, _debris_source(i))
	containers.clear_events()


## Gib source id for container i's debris (after the creature sprites).
func _debris_source(i: int) -> int:
	return swarm.type_count() + containers.kind_of(i)


func _emit_creature_cues(delta: float) -> void:
	for at: Vector2 in swarm.woke:
		CueBus.play(&"enemy_aggro", at)
	for at: Vector2 in hunters.called_from:
		CueBus.play(&"hunters_called", at)
	hunters.called_from.clear()
	for at: Vector2 in shots.wall_hits:
		CueBus.play(&"enemy_shot_wall", at)
	director.emit_cues(delta, _screen_rect())
	_emit_pattern_cues()
	swarm.woke.clear()
	shots.wall_hits.clear()
	shots.player_hits.clear()


## The shooters' glow, each volley, and the circles marked and blown up.
func _emit_pattern_cues() -> void:
	var events: Dictionary[StringName, PackedVector2Array] = {
		&"pattern_tell": troop.told,
		&"pattern_volley": troop.volleys,
		&"ring_burst": troop.rings,
		&"blast_mark": troop.marks.marked,
		&"blast_land": troop.marks.landed,
	}
	for cue: StringName in events:
		for at: Vector2 in events[cue]:
			CueBus.play(cue, at)
	troop.clear_events()


func _emit_raid_cues() -> void:
	for k: int in bulkheads.event_ids.size():
		CueBus.play(bulkheads.event_ids[k], bulkheads.event_positions[k])
	bulkheads.clear_events()
	for k: int in bit_doors.event_ids.size():
		CueBus.play(bit_doors.event_ids[k], bit_doors.event_positions[k])
	bit_doors.clear_events()
	_open_containers()
	for k: int in run.pods.event_ids.size():
		CueBus.play(run.pods.event_ids[k], run.pods.event_positions[k])
	run.pods.clear_events()
	if run.threat.just_locked:
		run.threat.just_locked = false
		CueBus.play(&"threat_lock", player.position)
		CueBus.play(&"horde_angered", player.position)
	if run.threat.just_reached != ThreatMeter.NONE:
		if lessons != null:
			lessons.rank_reached()
		CueBus.play(RANK_CUES[run.threat.just_reached], player.position)
		run.threat.just_reached = ThreatMeter.NONE
	_emit_oxygen_cues(run.oxygen)


## The low line, the 50%, 25% and 10% callouts and the last ten seconds.
func _emit_oxygen_cues(tank: OxygenTank) -> void:
	if tank.just_called > 0:
		_hud.show_message("OXYGEN %d%%" % tank.just_called, 2.0)
	if tank.just_low:
		CueBus.play(&"oxygen_low", player.position)
	elif tank.just_called > 0:
		CueBus.play(&"oxygen_callout", player.position)
	if tank.just_counted > 0:
		CueBus.play(&"oxygen_count", player.position)
	if tank.just_out:
		_hud.show_message("OUT OF OXYGEN", 2.0)
	tank.just_low = false
	tank.just_out = false
	tank.just_called = 0
	tank.just_counted = 0


## The shut bit door showing the F prompt, or -1 (none once the raid is over).
func _bit_door_in_reach() -> int:
	if _ended or player.state.is_dead():
		return -1
	return bit_doors.nearest_shut(player.position, raid_def.vend_reach)


## Pays bits from the haul to open bit door i (the deny cue if short).
func open_bit_door(i: int) -> bool:
	if not bit_doors.try_open(i, loot.haul):
		return false
	loot.bits_spent += bit_doors.price
	player.refresh_status()
	return true


## The life pod F would set off, or PodSet.NONE (none once the raid is over).
func _pod_in_reach() -> int:
	if _ended or player.state.is_dead():
		return PodSet.NONE
	return run.pods.in_reach(player.position)


## The machine showing the F prompt, or -1 (none once the raid is over).
func _vending_in_reach() -> int:
	if _ended or player.state.is_dead():
		return -1
	return vending.in_reach(player.position, raid_def.vend_reach)


func _update_hud() -> void:
	_hud.set_kit(
		consumables.stims,
		consumables.grenades,
		player.state.dashes,
		player.state.max_dashes,
		consumables.stims >= consumables.max_stims,
		consumables.grenades >= consumables.max_grenades,
	)
	_hud.set_threat(run.threat)
	_hud.set_oxygen(run.oxygen.seconds_left, run.oxygen.is_low(), run.oxygen.fraction())
	_hud.set_life_pod(null if _ended else run.pods)
	if DevTools.on:
		_show_debug()


func _show_debug() -> void:
	_hud.set_debug(
		"enemies %d  fps %d  sim %.2f ms  threat %d%%  [F1/F2 debug -/+%d: %d]  [F3 tuning]"
		% [
			swarm.count,
			Engine.get_frames_per_second(),
			sim_usec / 1000.0,
			roundi(run.threat.value),
			POPULATION_STEP,
			debug_population,
		]
	)


func _step_gore(delta: float) -> void:
	gore.step(delta, grid)
	profiler.lap("view_gore_step")
	for k: int in mini(gore.landings.size(), MAX_SPATTER_CUES):
		CueBus.play(&"gore_spatter", gore.landings[k])
	gore.landings.clear()
	_gibs.sync(gore)
	_gore_stains.sync(gore)
	_gore_droplets.sync(gore)


func _on_player_died() -> void:
	run.died(_last_hurt)
	_haul_at_end = loot.haul.snapshot()
	loot.haul.lose()


func _check_end() -> void:
	if not run.is_over() or _ended:
		return
	_ended = true
	if run.outcome == "extracted":
		player.visible = false
	_hud.set_life_pod(null)
	_hud.hide_pod_arrow()
	_hud.hide_prize_arrow()
	_hud.hide_quest_arrow()
	if run.outcome == "extracted" or _haul_at_end == null:
		_haul_at_end = loot.haul.snapshot()
	var worth: int = _haul_at_end.item_value(loot.catalog)
	_hud.show_run_end(
		RunSummary.text(
			run,
			_haul_at_end,
			loot.catalog,
			worth,
			_next_prompt(),
			_gun_at_risk(),
			_quest_lines(),
		)
	)
	# Driven, Main writes the row (after the pod screen, with what was kept).
	if write_run_log and OS.is_debug_build() and not driven:
		RunLog.append(_log_row())
	run_ended.emit(run.outcome)


## Tells the quests about an extraction, and says which ones the run moved.
func _quest_lines() -> PackedStringArray:
	var tracker: QuestTracker = _tracker()
	if tracker == null:
		return PackedStringArray()
	var extracted: bool = run.outcome == "extracted"
	if extracted:
		tracker.on_extract(
			run.threat.value,
			run.oxygen.seconds_left,
			_haul_at_end.value(loot.catalog),
		)
	return tracker.summary(extracted)


## The dev run log row (D1, close plan): loot_value is what was carried out
## (0 on death), loot_lost what a death took.
func _log_row() -> Dictionary:
	var value: int = _haul_at_end.value(loot.catalog)
	var extracted: bool = run.outcome == "extracted"
	var row: Dictionary = run.log_row(
		value if extracted else 0,
		loot.bits_spent,
		0 if extracted else value,
	)
	row["ritual_level"] = run_kit.ritual_level if run_kit != null else 0
	row["picks"] = " ".join(picks.held.labels())
	row["prize"] = prize.def.id if prize != null else ""
	row["prize_taken"] = prize.used if prize != null else 0
	row["machines"] = machines.words()
	row["machine_kills"] = machines.kills
	row["captains"] = captain.kills
	row["machine_damage"] = roundi(_tally.took_from(MachineDef.KNOWN))
	row.merge(_tally.row(consumables), true)
	row["hunts"] = scorpion.scorpion.words()
	row["parts"] = _haul_at_end.count_of_kind("monster_part", loot.catalog)
	if level != null:
		row["level"] = level.hulk.name
		row["infestation"] = level.hulk.infestation
		row["level_seed"] = level.hulk.level_seed
	return row


## The run log row the level would write now (tests).
func log_row_now() -> Dictionary:
	return _log_row() if _haul_at_end != null else { }


## Your own guns' names if this run risked them ("" for the freebie or none).
func _gun_at_risk() -> String:
	if run_kit == null or run_kit.freebie:
		return ""
	return Homecoming.gun_names(run_kit, loot.catalog)


## Esc: the pause menu over the HUD, the game paused (Draft 30).
func open_pause_menu() -> PauseMenu:
	if _pause_menu == null:
		_pause_menu = PAUSE_MENU.instantiate()
		_pause_menu.quit_confirmed.connect(abandon)
		_pause_menu.lessons_skipped.connect(FirstRun.skip.bind(Session.profile))
		_hud.add_child(_pause_menu)
	_pause_menu.gun_name = _gun_at_risk()
	_pause_menu.notes = _pause_notes()
	_pause_menu.has_lessons = Session.profile.lessons_on
	_pause_menu.cue_at = player.position
	_pause_menu.open()
	return _pause_menu


func _pause_notes() -> PauseNotes:
	var content: LevelContent = Session.level_content()
	var wants: Array[QuestDef] = content.active_quests()
	return PauseNotes.of(
		TrackList.of(Session.profile, loot.catalog, Session.progression()),
		Session.profile,
		loot.haul,
		loot.catalog,
		wants.filter(
			func(quest: QuestDef) -> bool:
				return Session.hulk == null or Session.hulk.holds_quest(quest.biome),
		),
		_tracker(),
	)


func pause_menu() -> PauseMenu:
	return _pause_menu


## Quit from the pause menu: the run ends as a death, cause "abandoned"
## (§10: leaving a run is a loss). The death panel follows on the next tick.
func abandon() -> void:
	if _ended or run.is_over():
		return
	run.died("abandoned")
	_haul_at_end = loot.haul.snapshot()
	loot.haul.lose()


func _next_prompt() -> String:
	if not driven:
		return Settings.key("interact") + "  raid again"
	var where: String = "pod" if run.outcome == "extracted" else "mothership"
	return "%s  to the %s" % [Settings.key("interact"), where]


## Leaves the end panel (F): driven, reports the result once; on its own,
## restarts.
func leave() -> void:
	if not _ended:
		return
	if driven:
		if not _finished_sent:
			_finished_sent = true
			finished.emit(result())
		return
	restart_requested.emit()
	if restart_on_interact:
		_restart()


## The run's result once it is over (null before): what came out and the
## run log row.
func result() -> RaidResult:
	if not _ended:
		return null
	var out := RaidResult.new()
	out.outcome = run.outcome
	if run.outcome == "extracted":
		out.haul = _haul_at_end
	else:
		out.lost = _haul_at_end
	out.pod_def = pod_def
	out.plain_gear = run.difficulty.plain_gear
	out.kit_left = kit_left()
	out.log_row = _log_row()
	return out


func _restart() -> void:
	_restart_with(generated)


## Replaces this level with a fresh one, generated or on the test level.
func _restart_with(use_generated: bool) -> void:
	var fresh: RaidLevel = load(scene_file_path).instantiate()
	fresh.generated = use_generated
	get_parent().add_child(fresh)
	queue_free()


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
