extends GdUnitTestSuite
## Saves PNGs of the Stage 2a test level to out/screenshots/ for a human
## check of the raid HUD (threat meter and rank, oxygen, life pod
## banner and vignette, pod arrow, run end panel), bulkheads, pods, mixed creatures and
## enemy fire, and the 2b roster (lasso tendril, howler tell, nest, bloater,
## looks-only variants). Needs a real renderer: run without --headless. Gameplay is
## advanced by stepping the level directly, then a few frames are drawn.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const POD_SCREEN := preload("res://scenes/ui/pod_screen.tscn")
const GUNS: Array[String] = [
	"flamethrower",
	"saw_launcher",
	"rail_lance",
	"arc_gun",
	"optic_nerve",
	"tar_gun",
	"mine_layer",
	"drop_turret",
	"nailgun",
	"brood_sac",
	"cluster_mortar",
	"maw",
]
const SIZES := { "1080p": Vector2i(1920, 1080), "1440p": Vector2i(2560, 1440) }


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()
	Session.reset()


## Near B1 with it closed (F prompt), in the hall's sleepers, threat nearly at S.
func test_raid_level_hall_screenshots_saved() -> void:
	for label: String in SIZES:
		var path: String = _out("raid_level_hall_%s.png" % label)
		await _capture(
			SIZES[label],
			_level(
				func(level: RaidLevel) -> void:
					level.player.position = RoomGrid.cell_center(Vector2i(19, 28))
					level.bulkheads.toggle_nearest(
						level.player.position,
						level.swarm,
						Vector2(-999, -999),
						1.0,
					)
					level.run.threat.value = 80.0
					level.raid_def.agro_radius = 300.0
					_play_ahead(level, 30),
			),
			path,
		)
		assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 40: a life pod set off across the level: the horde, locked threat and
## the arrow back to the pod.
func test_raid_level_horde_screenshot_saved() -> void:
	var path: String = _out("raid_level_horde_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.player.position = RoomGrid.cell_center(Vector2i(28, 26))
				level.run.threat.add(88.0)
				level.run.start_pod(0)
				_play_ahead(level, 240),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 53: each kind of new gun in use, among a crowd.
func test_raid_level_gun_screenshots_saved() -> void:
	for id: String in GUNS:
		var path: String = _out("gun_%s_1080p.png" % id)
		await _capture(SIZES["1080p"], _level(_shoot_ahead.bind(id)), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func _shoot_ahead(level: RaidLevel, id: String) -> void:
	level.player.position = RoomGrid.cell_center(Vector2i(28, 26))
	for k: int in 14:
		level.spawn_enemy(level.player.position + Vector2(60 + (k % 5) * 26, -40 + k * 6))
	var gun: WeaponDef = GameData.weapon(id).at_stage(3)
	var muzzle: Vector2 = level.player.position + Vector2(14, 0)
	for k: int in 12:
		if gun.mode == "shots":
			level.projectiles.fire(
				muzzle,
				Vector2.from_angle(randf_range(-0.2, 0.2)),
				gun,
				gun.shot_style(),
			)
		elif k % 4 == 3:
			var to: Vector2 = level.player.position + Vector2(70 + k * 6, k * 5 - 25)
			level.rig.fire(gun, muzzle, Vector2.RIGHT, to, level.grid, level.swarm)
		_play_ahead(level, 3 if k < 11 else 1)


func test_raid_level_pod_screenshot_saved() -> void:
	var path: String = _out("raid_level_pod_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.player.position = level.layout.pods[0]
				level.run.start_pod(0)
				level.run.oxygen.seconds_left = 45.0
				_play_ahead(level, 240),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


func test_raid_level_run_end_screenshot_saved() -> void:
	var path: String = _out("raid_level_run_end_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.player.position = level.layout.pods[1]
				level.raid_def.pod_seconds = 3.0
				level.run.start_pod(1)
				for id: String in [
					"volatile_isotope",
					"neural_cluster",
					"reliquary_shard",
					"smg_blueprint",
					"scrap_plating",
				]:
					level.loot.haul.add_item(id, 12)
				_play_ahead(level, 660),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## The pod screen after an extraction with a haul over the pod's 12 slots:
## quest item first, "Pod full" dashed slots past 12. It is its own screen
## since Stage 5 (Main shows it after the raid). `then` acts on the screen.
func _pod_level(stash_free: int, then: Callable) -> PodScreen:
	Session.reset()
	Session.stash.capacity = 60
	for i: int in 60 - stash_free:
		Session.stash.store([PodSlot.make(1000 + i, "scrap_plating", 1)])
	var pod_def: PodDef = GameData.pod()
	pod_def.stash_capacity = 60
	var haul := RaidHaul.new()
	haul.add_bits(148)
	for id: String in [
		"flight_recorder",
		"reliquary_shard",
		"gold_filament",
		"gyro_core",
		"neural_cluster",
		"smg",
		"rifle_blueprint",
		"servo_motor",
		"catalyst_ampoule",
		"glandular_sac",
		"reagent_vial",
		"tissue_sample",
	]:
		haul.add_item(id, 3 if id.contains("_") else 1)
	haul.add_item("scrap_plating", 120)
	var screen: PodScreen = POD_SCREEN.instantiate()
	screen.open(haul, GameData.catalog(), pod_def, Session.stash, Session.bit_pool)
	# Stage 5 step 3: your own gun goes home and bought supplies refund.
	screen.homecoming_line = "RIFLE returns to your loadout"
	screen.refund_line = "Unused supplies: 1 stim, 1 grenade  +80 bits refund"
	screen.ready.connect(
		func() -> void:
			then.call(screen),
	)
	return screen


func test_raid_level_pod_screen_screenshots_saved() -> void:
	for label: String in SIZES:
		var path: String = _out("pod_screen_%s.png" % label)
		await _capture(
			SIZES[label],
			_pod_level(
				60,
				func(screen: PodScreen) -> void:
					screen.sort.toggle(screen.sort.in_place(PodSort.POD)[1].uid)
					screen.sort.toggle(screen.sort.in_place(PodSort.POD)[2].uid)
					screen.refresh(),
			),
			path,
		)
		assert_bool(FileAccess.file_exists(path)).is_true()


## Stash nearly full (striped "Stash full" slots) and the recycle confirm open.
func test_raid_level_pod_screen_confirm_screenshot_saved() -> void:
	var path: String = _out("pod_screen_confirm_1080p.png")
	await _capture(
		SIZES["1080p"],
		_pod_level(
			5,
			func(screen: PodScreen) -> void:
				var pod: Array[PodSlot] = screen.sort.in_place(PodSort.POD)
				screen.sort.move(pod.slice(8, 12), PodSort.RECYCLER)
				screen.refresh()
				screen.ask_recycle(),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## A full stash: only the quest item fits (it always goes home).
func test_raid_level_pod_screen_stash_full_screenshot_saved() -> void:
	var path: String = _out("pod_screen_stash_full_1080p.png")
	await _capture(
		SIZES["1080p"],
		_pod_level(
			0,
			func(screen: PodScreen) -> void:
				screen.say("Bounty items can't be recycled"),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Death with a haul: the red LOST line.
func test_raid_level_run_end_death_screenshot_saved() -> void:
	var path: String = _out("raid_level_run_end_death_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.loot.haul.add_bits(148)
				level.loot.haul.add_item("scrap_plating", 12)
				level.loot.haul.add_item("neural_cluster", 2)
				level.player.take_hit(99999.0)
				_play_ahead(level, 10),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Ground loot of every tier just outside the magnet (beams, frames, bits),
## a haul on the HUD and a rare pickup toast.
func test_raid_level_loot_screenshot_saved() -> void:
	var path: String = _out("raid_level_loot_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.player.position = RoomGrid.cell_center(Vector2i(28, 26))
				var ground: GroundLoot = level.loot.ground
				var k: int = 0
				for id: String in LOOT_SHOWN:
					var at: Vector2 = level.player.position + Vector2.from_angle(
						k * TAU / LOOT_SHOWN.size()
					) * 130.0
					ground.add_piece(at, id, 3)
					k += 1
				level.loot.haul.add_bits(148)
				level.loot.haul.add_item("gyro_core", 1)
				var catalog: ItemCatalog = GameData.catalog()
				var core: ItemDef = catalog.item("gyro_core")
				level.hud().show_toast(core.name, Rarity.color(core.tier), core, catalog)
				level.set_physics_process(false)
				for i: int in 20:
					level._process(1.0 / 60.0)
				level.set_physics_process(true),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Bits as pixels (Draft 23): a nest fountain settling out of reach, a
## brute's and a crate's worth of pixels, two folded 2x2 nuggets, and a
## pile inside the magnet streaming into the player.
func test_raid_level_bit_pixels_screenshot_saved() -> void:
	var path: String = _out("raid_level_bit_pixels_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				var at: Vector2 = RoomGrid.cell_center(Vector2i(28, 26))
				level.player.position = at
				var grains: BitGrains = level.loot.ground.grains
				level.loot.drop_from("nest", at + Vector2(150, -40), 60.0)
				grains.burst(at + Vector2(-140, -60), 9)
				grains.burst(at + Vector2(-120, 70), 6)
				grains.spill(at + Vector2(100, 90), 6, 2)
				for i: int in 24:
					level._physics_process(1.0 / 60.0)
				grains.burst(at + Vector2(50, 10), 14)
				for i: int in 30:
					level._physics_process(1.0 / 60.0)
				for i: int in 3:
					level._process(1.0 / 60.0),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Hall cover: a crate cluster, one just broken (debris and loot in the
## air), one chipped; lockers and crates elsewhere stay out of frame.
func test_raid_level_containers_screenshot_saved() -> void:
	var path: String = _out("raid_level_containers_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.player.position = RoomGrid.cell_center(Vector2i(25, 22))
				var boxes: Containers = level.containers
				boxes.damage(boxes.index_at(Vector2i(28, 20)), 40.0, Vector2.RIGHT)
				boxes.damage(boxes.index_at(Vector2i(29, 19)), 10.0, Vector2.RIGHT)
				for i: int in 8:
					level._physics_process(1.0 / 60.0),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


const LOOT_SHOWN: Array[String] = [
	"bits",
	"scrap_plating",
	"revolver",
	"reagent_vial",
	"gyro_core",
	"stim",
	"neural_cluster",
	"bits",
	"star_pearl",
	"grenade",
	"smg_blueprint",
	"volatile_isotope",
]


## Roster arena: lasso holding the player, howler charging, nest, bloater
## and a line of swarmers showing their variants. No firing.
## The kit (Draft 20): two grenades in flight (one high in its arc, one
## landed with its fuse lit), a grenade blast ring and the stim rings.
func test_raid_level_kit_screenshot_saved() -> void:
	var path: String = _out("raid_level_kit_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.player.position = RoomGrid.cell_center(Vector2i(28, 26))
				var at: Vector2 = level.player.position
				level.kit.throw_grenade(at, at + Vector2(-150, 60), level.grid)
				for i: int in 25:
					level._physics_process(1.0 / 60.0)
				level.kit.throw_grenade(at, at + Vector2(180, -40), level.grid)
				for i: int in 10:
					level._physics_process(1.0 / 60.0)
				CueBus.play(&"grenade_blast", at + Vector2(40, 150))
				CueBus.play(&"stim_use", at),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Three machines (stim, grenade, stim) with 45 bits: affordable, the first
## with the F prompt.
func test_raid_level_vending_screenshot_saved() -> void:
	var rows: Array[String] = []
	for y: int in 9:
		var row: String = ""
		for x: int in 30:
			if x == 0 or y == 0 or x == 29 or y == 8:
				row += "#"
			elif Vector2i(x, y) == Vector2i(5, 4):
				row += "P"
			elif x in [6, 12, 18] and y in [3, 4]:
				row += { 6: "H", 12: "G", 18: "H" }[x]
			else:
				row += "."
		rows.append(row)
	for size: String in ["1080p", "1440p"]:
		var path: String = _out("raid_level_vending_%s.png" % size)
		var level: RaidLevel = _level(
			func(lvl: RaidLevel) -> void:
				lvl.loot.haul.add_bits(45)
				lvl._process(1.0 / 60.0),
		)
		level.rows_override = PackedStringArray(rows)
		await _capture(SIZES[size], level, path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func test_raid_level_roster_screenshot_saved() -> void:
	var rows: Array[String] = []
	for y: int in 17:
		var row: String = ""
		for x: int in 30:
			if x == 0 or y == 0 or x == 29 or y == 16:
				row += "#"
			elif Vector2i(x, y) == Vector2i(6, 8):
				row += "P"
			else:
				row += ROSTER_PUT.get(Vector2i(x, y), ".")
		rows.append(row)
	var path: String = _out("raid_level_roster_1080p.png")
	var level: RaidLevel = _level(
		func(lvl: RaidLevel) -> void:
			lvl.raid_def.agro_radius = 2000.0
			for i: int in 100:
				lvl._physics_process(1.0 / 60.0)
				lvl._process(1.0 / 60.0)
				lvl.effects()._process(1.0 / 60.0),
	)
	level.rows_override = PackedStringArray(rows)
	await _capture(SIZES["1080p"], level, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Drafts 54-57: in the corner with stars outside, each item shape on the
## ground, a refused stim and grenade, and a blueprint landing.
func test_raid_level_corner_loot_screenshot_saved() -> void:
	var path: String = _out("raid_level_corner_loot_1080p.png")
	var level: RaidLevel = _level(
		func(lvl: RaidLevel) -> void:
			lvl.raid_def.agro_radius = 0.0
			lvl.player.position = Vector2(100, 100)
			lvl.consumables.add_stims(99)
			lvl.consumables.add_grenades(99)
			var ids: Array[String] = [
				"scrap_plating",
				"minigun",
				"helmet_rare",
				"heart_uncommon",
				"tar_gun_blueprint",
				"flight_recorder",
			]
			for k: int in ids.size():
				lvl.loot.ground.add_piece(Vector2(200 + 44 * k, 180), ids[k], 1)
			lvl.loot.ground.add_piece(Vector2(80, 140), "stim", 1)
			lvl.loot.ground.add_piece(Vector2(125, 140), "grenade", 1)
			_play_ahead(lvl, 4)
			while lvl.loot.blueprints_at.is_empty():
				lvl.loot.drop_from("terminal", Vector2(330, 90), 50.0)
			_play_ahead(lvl, 12),
	)
	var rows: Array[String] = []
	for y: int in 17:
		rows.append("#".repeat(30) if y == 0 or y == 16 else "#" + ".".repeat(28) + "#")
	rows[8] = "#.....P" + ".".repeat(22) + "#"
	rows[14] = "#..O" + ".".repeat(25) + "#"
	level.rows_override = PackedStringArray(rows)
	await _capture(SIZES["1080p"], level, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 41: each elite beside its plain creature, and a lucky drop.
func test_raid_level_elites_and_lucky_drop_screenshot_saved() -> void:
	var rows: Array[String] = []
	for y: int in 17:
		rows.append("#".repeat(30) if y == 0 or y == 16 else "#" + ".".repeat(28) + "#")
	rows[8] = "#.....P" + ".".repeat(22) + "#"
	rows[14] = "#..O" + ".".repeat(25) + "#"
	var path: String = _out("raid_level_elites_1080p.png")
	var level: RaidLevel = _level(
		func(lvl: RaidLevel) -> void:
			var y: float = 100.0
			for id: String in RaidLevel.ELITE_KINDS:
				lvl.spawn_enemy(Vector2(520, y), id, false)
				lvl.spawn_enemy(Vector2(580, y), EnemyDef.elite_id(id), false)
				y += 80.0
			lvl.raid_def.agro_radius = 0.0
			lvl.loot.roller.lucky_chance = 1.0
			lvl.loot.roller.top_tier = Rarity.RARE
			while lvl.loot.lucky_at.is_empty():
				lvl.loot.drop_from("crate", Vector2(330, 250), 100.0)
			_play_ahead(lvl, 12),
	)
	level.rows_override = PackedStringArray(rows)
	level.difficulty_override = DifficultyDef.from_dict({ "elite_share": 0.0001 })
	await _capture(SIZES["1080p"], level, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


const ROSTER_PUT := {
	Vector2i(12, 8): "l",
	Vector2i(20, 3): "h",
	Vector2i(24, 12): "N",
	Vector2i(18, 13): "u",
	Vector2i(25, 3): "w",
	Vector2i(26, 4): "w",
	Vector2i(27, 5): "w",
	Vector2i(26, 6): "w",
	Vector2i(27, 7): "w",
	Vector2i(25, 8): "w",
	Vector2i(3, 14): "O",
}


## Draft 59: the follower beside a brute, the mark it is about to step to, and
## monster parts of each kind on the floor.
func test_raid_level_follower_and_parts_screenshot_saved() -> void:
	var path: String = _out("raid_level_follower_1080p.png")
	var level: RaidLevel = _level(_place_follower)
	level.difficulty_override = RitualRules.deepened(
		GameData.rituals(),
		DifficultyDef.find(GameData.level_content().difficulties, "good_luck"),
		GameData.rituals().max_level(),
	)
	await _capture(SIZES["1080p"], level, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func _place_follower(level: RaidLevel) -> void:
	var cell := Vector2i(28, 26)
	level.player.position = RoomGrid.cell_center(cell)
	var parts: Array[String] = ["rust_finger", "glass_twins", "meat_throat", "black_heart"]
	for k: int in parts.size():
		var at: Vector2 = RoomGrid.cell_center(cell + Vector2i(k * 2 - 3, 4))
		level.loot.ground.add_piece(at, parts[k], 1, true)
	level.spawn_enemy(RoomGrid.cell_center(cell + Vector2i(-6, -3)), "brute", false)
	var far: Vector2 = RoomGrid.cell_center(cell + Vector2i(8, -2))
	var i: int = level.spawn_enemy(far, "follower", true)
	level.swarm.ability_timer[i] = level.swarm.def_of(i).blink_interval
	_play_ahead(level, 12)


## Draft 86: each machine quiet, in its warning and on, with a crowd round it.
func test_machine_screenshots_saved() -> void:
	var boxes: Dictionary[String, Rect2i] = {
		MachineDef.HAULER: Rect2i(18, 23, 18, 2),
		MachineDef.FIRE_PIPE: Rect2i(26, 24, 4, 1),
		MachineDef.ARC_COIL: Rect2i(30, 24, 2, 2),
		MachineDef.MAW: Rect2i(30, 24, 3, 3),
	}
	for id: String in boxes:
		for state: String in ["quiet", "warning", "on"]:
			var path: String = _out("machine_%s_%s.png" % [id, state])
			var level: RaidLevel = _level(_show_machine.bind(state))
			level.machine_override = [MachineSite.make(id, boxes[id])]
			await _capture(SIZES["1080p"], level, path)
			assert_bool(FileAccess.file_exists(path)).is_true()


func _show_machine(level: RaidLevel, state: String) -> void:
	level.player.position = RoomGrid.cell_center(Vector2i(28, 27))
	var clock: MachineClock = level.machines.machines[0].clock
	var starts: Dictionary[String, float] = {
		"quiet": 1.0,
		"warning": clock.period - clock.on - clock.tell * 0.3,
		"on": clock.period - clock.on * 0.6,
	}
	level.machines.seconds = starts[state]
	_play_ahead(level, 2)
	level.set_physics_process(false) # Or it goes on while the shot is taken.


func _level(prepare: Callable) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.invulnerable = true
	level.write_run_log = false
	level.ready.connect(
		func() -> void:
			prepare.call(level),
	)
	return level


## Runs the level for `ticks` ticks immediately, firing to the right; the
## per-frame step runs too so effects fade and gore lands as in play.
func _play_ahead(level: RaidLevel, ticks: int) -> void:
	level.set_physics_process(false)
	level.player._mouse_screen = Vector2(700, 270)
	Input.action_press("fire")
	for i: int in ticks:
		level._physics_process(1.0 / 60.0)
		level._process(1.0 / 60.0)
		level.effects()._process(1.0 / 60.0)
	Input.action_release("fire")
	level.set_physics_process(true)


func _out(file: String) -> String:
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../out/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join(file)


func _capture(window_size: Vector2i, content: Node, path: String) -> void:
	var host: SubViewport = auto_free(SubViewport.new())
	host.size = window_size
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(host)
	var game: Node = MAIN.instantiate()
	game.raid_scene = null
	host.add_child(game)
	game.get_node("GameScreen").show_content(content)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png(path)
	host.queue_free()


## Stage 5 step 3: after a freebie run the SMG becomes yours; nothing refunds.
func test_raid_level_pod_screen_freebie_screenshot_saved() -> void:
	var path: String = _out("pod_screen_freebie_1080p.png")
	await _capture(
		SIZES["1080p"],
		_pod_level(
			60,
			func(screen: PodScreen) -> void:
				(screen.get_node("Homecoming") as Label).text = "SMG becomes yours (stash)"
				(screen.get_node("Refund") as Label).text = "",
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Things picked with no room at home: CLEAR and SEND, and the longest line of guns.
func test_raid_level_pod_screen_picked_screenshot_saved() -> void:
	var path: String = _out("pod_screen_picked_1080p.png")
	await _capture(
		SIZES["1080p"],
		_pod_level(
			0,
			func(screen: PodScreen) -> void:
				(screen.get_node("Homecoming") as Label).text = (
					"RIFLE and DROP TURRET and your gear return to your loadout"
				)
				screen.sort.select_all(PodSort.POD)
				screen.refresh(),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Stage 5 step 3: the pause menu and its quit confirm (naming your rifle).
func test_raid_level_pause_menu_screenshots_saved() -> void:
	for label: String in SIZES:
		for confirm: bool in [false, true]:
			var path: String = _out("pause_%s_%s.png" % ["confirm" if confirm else "menu", label])
			await _capture(
				SIZES[label],
				_level(
					func(level: RaidLevel) -> void:
						var kit := RunKit.new()
						kit.weapon_ids[0] = "rifle"
						level.run_kit = kit
						_play_ahead(level, 30)
						var menu: PauseMenu = level.open_pause_menu()
						if confirm:
							menu.ask_quit(),
				),
				path,
			)
			get_tree().paused = false
			assert_bool(FileAccess.file_exists(path)).is_true()


## An S rank and the last seconds of air.
func test_raid_level_rank_and_oxygen_screenshots_saved() -> void:
	for label: String in SIZES:
		var path: String = _out("raid_level_rank_s_%s.png" % label)
		await _capture(
			SIZES[label],
			_level(
				func(level: RaidLevel) -> void:
					level.player.position = RoomGrid.cell_center(Vector2i(28, 26))
					level.run.oxygen.seconds_left = 7.5
					level.hud().set_buffs(PackedStringArray(["DMG +10%", "OXYGEN +20 s"]))
					_play_ahead(level, 20)
					level.run.threat.add(95.0)
					_play_ahead(level, 5),
			),
			path,
		)
		assert_bool(FileAccess.file_exists(path)).is_true()


## Stage 8: the run-start buff line, two dashes and an upgraded health bar.
func test_raid_level_upgraded_hud_screenshot_saved() -> void:
	var path: String = _out("raid_level_upgraded_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				var kit := RunKit.new()
				kit.weapon_ids = ["smg", "bay_shotgun"]
				kit.stims = 2
				kit.grenades = 3
				kit.upgrades = Upgrades.new()
				kit.start_buffs = RunBuffs.new(GameData.buffs(), 3, 1)
				for id: String in ["damage_up", "oxygen_up", "magnet_up"]:
					kit.start_buffs.add(id)
				for tree: TreeDef in GameData.progression().trees:
					for node: UpgradeNode in tree.nodes:
						kit.upgrades.add(node)
				level.run_kit = kit
				level._apply_run_kit()
				level.refresh_buffs()
				level.hud().set_buffs(PackedStringArray(["DMG +10%", "OXYGEN +20 s"]))
				_play_ahead(level, 20),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 40: the pod is ready and waiting, the player just outside its zone.
func test_raid_level_pod_ready_screenshot_saved() -> void:
	var path: String = _out("raid_level_pod_ready_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				var out: Vector2 = level.layout.pod_facings[0]
				level.player.position = level.layout.pods[0] + out * 112.0
				level.run.threat.add(65.0)
				level.raid_def.pod_seconds = 1.0
				level.run.start_pod(0)
				_play_ahead(level, 90),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 76: a fire build in a crowd, just after a dash that leaves fire.
func test_raid_level_fire_build_screenshot_saved() -> void:
	var path: String = _out("raid_fire_build_1080p.png")
	var level: RaidLevel = _level(
		func(made: RaidLevel) -> void:
			made.player.position = RoomGrid.cell_center(Vector2i(28, 26))
			for k: int in 70:
				var ring := Vector2.from_angle(k * 2.4) * (50.0 + k * 0.8)
				made.swarm.spawn(made.player.position + ring, 0, true)
			made.swarm.reindex()
			Input.action_press("dash")
			_play_ahead(made, 34)
			Input.action_release("dash"),
	)
	level.run_kit = _fire_kit()
	await _capture(SIZES["1080p"], level, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func _fire_kit() -> RunKit:
	var kit := RunKit.new()
	kit.weapon_ids = ["smg", ""]
	kit.gear.resize(GearRules.WORN_SLOTS)
	for k: int in 4:
		kit.gear[k] = PodSlot.make(k + 1, GearRules.PIECES[k] + "_epic", 1)
		kit.gear[k].buffs = ["light", "pop", "spread"] if k < 3 else ["trail", "thump", "hot"]
	return kit


## Draft 53: hovering gear, with the longest effect there is.
func test_raid_level_pod_screen_gear_hover_screenshot_saved() -> void:
	var path: String = _out("pod_screen_gear_1080p.png")
	await _capture(SIZES["1080p"], _pod_level(60, _hover_gear), path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func _hover_gear(screen: PodScreen) -> void:
	for id: String in ["nerve_epic", "helmet_rare", "minigun", "maw"]:
		screen.sort.slots.append(PodSlot.make(900 + screen.sort.slots.size(), id, 1))
	var nerve: PodSlot = screen.sort.slots[screen.sort.slots.size() - 4]
	nerve.buffs = ["max_health", "riposte", "wind"]
	screen.refresh()
	screen._ticket.show_item(nerve, screen.sort.catalog, null, screen.sort.value_of(nerve))
