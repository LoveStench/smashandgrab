extends GdUnitTestSuite
## Player-facing container flows: shots, melee and blasts break crates and
## lockers open; they burst into loot with cues and debris; enemy shots stop
## at them; the swarm cannot pass an intact one and takes the gap once it
## is broken; breaking adds a little threat.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
# Crate next to the player (4,2); crate plugging the only gap in the wall
# (8,2); locker (13,2), one cell like a crate (Draft 28).
const ROOM: Array[String] = [
	"#################",
	"#.......#......O#",
	"#..PC...C....L..#",
	"#.......#.......#",
	"#.......#.......#",
	"#################",
]
const GAP := Vector2i(8, 2)

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Input.action_release("melee")


func _start(invulnerable: bool = true) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(ROOM)
	_level.place_sleepers = false
	_level.invulnerable = invulnerable
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _index(cell: Vector2i) -> int:
	return _level.containers.index_at(cell)


func _shoot(from: Vector2, damage: float) -> void:
	var weapon: WeaponDef = TestDefs.weapon({ "damage": damage, "pierce": 3 })
	_level.projectiles.fire(from, Vector2.RIGHT, weapon, 0)
	await _ticks(20)


func test_containers_level_places_crates_and_locker_as_solid() -> void:
	await _start()
	assert_int(_level.containers.count()).is_equal(3)
	assert_bool(_level.grid.is_solid(GAP)).is_true()
	assert_bool(_level.grid.is_solid(Vector2i(13, 2))).is_true()
	assert_bool(_level.grid.is_solid(Vector2i(13, 3))).is_false()


func test_containers_shot_breaks_crate_with_loot_debris_and_cues() -> void:
	await _start()
	var threat_before: float = _level.run.threat.value
	await _shoot(Vector2(200, 80), 50.0)
	assert_bool(_level.containers.is_broken(_index(GAP))).is_true()
	assert_bool(_level.grid.is_solid(GAP)).is_false()
	assert_array(_cues).contains([&"container_break", &"loot_burst"])
	assert_array(_cues).not_contains([&"bullet_wall"])
	assert_int(_level.gore.gib_count + _level.gore.gib_landed_positions.size()).is_greater(0)
	assert_float(_level.run.threat.value).is_equal(
		threat_before + _level.raid_def.threat_per_container
	)


func test_containers_shot_stops_in_container_even_when_piercing() -> void:
	await _start()
	await _shoot(Vector2(200, 80), 10.0)
	assert_float(_level.containers.hp[_index(GAP)]).is_equal(30.0)
	assert_float(_level.containers.hp[_index(Vector2i(13, 2))]).is_equal(120.0)
	assert_array(_cues).contains([&"container_hit"])
	assert_array(_cues).not_contains([&"container_break", &"bullet_wall"])


func test_containers_wall_hit_still_plays_bullet_wall() -> void:
	await _start()
	_level.projectiles.fire(Vector2(200, 80), Vector2.UP, TestDefs.weapon(), 0)
	await _ticks(20)
	assert_array(_cues).contains([&"bullet_wall"])


## Owner playtest (Draft 36): one punch opens a crate (it used to take five).
func test_containers_one_punch_breaks_the_crate_in_front() -> void:
	await _start()
	var crate: int = _index(Vector2i(4, 2))
	_runner.simulate_action_press("melee")
	await _ticks(2)
	_runner.simulate_action_release("melee")
	await _ticks(2)
	assert_bool(_level.containers.is_broken(crate)).is_true()
	assert_array(_cues).contains([&"melee_swing", &"container_break"])


func test_containers_bloater_blast_breaks_nearby_crate() -> void:
	await _start()
	var i: int = _level.spawn_enemy(Vector2(310, 80), "bloater", false)
	_level.swarm.damage(i, 99999.0, Vector2.RIGHT)
	await _ticks(3)
	assert_bool(_level.containers.is_broken(_index(GAP))).is_true()
	assert_array(_cues).contains([&"bloater_burst", &"container_break"])


func test_containers_locker_breaks_open() -> void:
	await _start()
	assert_bool(_level.grid.is_solid(Vector2i(13, 3))).is_false()
	_level.containers.damage(_index(Vector2i(13, 2)), 120.0, Vector2.RIGHT)
	await _ticks(2)
	assert_bool(_level.grid.is_solid(Vector2i(13, 2))).is_false()
	assert_array(_cues).contains([&"container_break", &"loot_burst"])


func test_containers_enemy_shot_stops_at_crate() -> void:
	await _start(false)
	var health: float = _level.player.state.health
	_level.shots.fire(Vector2(330, 80), Vector2.LEFT, 200.0, 20.0)
	await _ticks(60)
	assert_int(_level.shots.count).is_equal(0)
	assert_float(_level.player.state.health).is_equal(health)
	assert_array(_cues).contains([&"enemy_shot_wall"])


func test_containers_swarm_cannot_pass_intact_crate() -> void:
	await _start()
	_level.spawn_enemy(RoomGrid.cell_center(Vector2i(12, 4)), "swarmer", true)
	await _ticks(240)
	assert_float(_level.swarm.positions[0].x).is_greater(GAP.x * RoomGrid.TILE)
	assert_float(_level.containers.hp[_index(GAP)]).is_equal(40.0)


func test_containers_swarm_takes_the_gap_once_crate_breaks() -> void:
	await _start()
	_level.containers.damage(_index(GAP), 40.0)
	_level.spawn_enemy(RoomGrid.cell_center(Vector2i(12, 4)), "swarmer", true)
	await _ticks(240)
	assert_float(_level.swarm.positions[0].distance_to(_level.player.position)).is_less(60.0)


func test_containers_view_draws_intact_ones_and_flashes_on_hit() -> void:
	await _start()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_level.container_view().drawn_count()).is_equal(3)
	_level.containers.damage(_index(Vector2i(13, 2)), 10.0)
	await get_tree().process_frame
	assert_bool(_level.container_view().is_flashing(_index(Vector2i(13, 2)))).is_true()
	await _ticks(20)
	assert_bool(_level.container_view().is_flashing(_index(Vector2i(13, 2)))).is_false()


func test_containers_view_drops_broken_one() -> void:
	await _start()
	_level.containers.damage(_index(GAP), 40.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_level.container_view().drawn_count()).is_equal(2)


## Draft 28: brutes stuck on crates smash them; other creatures never do.
func test_containers_brute_smashes_crate_it_touches() -> void:
	await _start()
	_level.spawn_enemy(RoomGrid.cell_center(Vector2i(9, 2)), "brute", true)
	await _ticks(90)
	assert_bool(_level.containers.is_broken(_index(GAP))).is_true()
	assert_array(_cues).contains([&"container_break", &"loot_burst"])


func test_containers_swarmer_pressed_on_crate_never_smashes_it() -> void:
	await _start()
	_level.spawn_enemy(RoomGrid.cell_center(Vector2i(9, 2)), "swarmer", true)
	await _ticks(120)
	assert_float(_level.containers.hp[_index(GAP)]).is_equal(40.0)
