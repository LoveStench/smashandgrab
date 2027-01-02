extends GdUnitTestSuite
## What each machine does (Draft 86), without a scene.

const TICK := 1.0 / 60.0
const SCREEN := Rect2(0, 0, 960, 540)
const FAR := Vector2(900, 500)

var _swarm: SwarmSim
var _grid: RoomGrid
var _shots: ProjectileSim
var _enemy_shots: EnemyShotSim
var _machines: RaidMachines
var _run: MachineRun
var _brute: int


func before_test() -> void:
	var rows := PackedStringArray(["#".repeat(30)])
	for y: int in 15:
		rows.append("#" + ".".repeat(28) + "#")
	rows.append("#".repeat(30))
	_grid = RoomGrid.from_rows(rows)
	_swarm = SwarmSim.new(GameData.enemy("swarmer"), 200, _grid.size_pixels())
	_brute = _swarm.add_type(GameData.enemy("brute"))
	_shots = ProjectileSim.new(16)
	_enemy_shots = EnemyShotSim.new(16)


func _put(id: String, box: Rect2i, vertical: bool = false) -> void:
	var defs: Dictionary[String, MachineDef] = GameData.level_content().machines
	_machines = RaidMachines.new([MachineSite.make(id, box, vertical)], defs)
	_machines.block(_grid)
	_machines.name_sources(_shots)
	_run = _machines.machines[0]


func _add(at: Vector2, type: int = 0) -> int:
	var i: int = _swarm.spawn(at, type, true)
	_swarm.reindex()
	return i


func _step(player: Vector2 = FAR, screen: Rect2 = SCREEN) -> void:
	_machines.step(TICK, _swarm, _grid, _shots, _enemy_shots, player, screen)


## Just before the machine turns on, so the next step is its first on.
func _to_on() -> void:
	_machines.seconds = _run.clock.period - _run.clock.on - TICK * 0.5
	_run.clock.at(_machines.seconds)
	assert_int(_run.clock.state).is_equal(MachineClock.State.TELL)


func _is_hurt(i: int) -> bool:
	return _swarm.health[i] < _swarm.full_health(i)


func test_maw_hits_what_touches_it_and_not_a_pixel_further() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	var reach: float = _run.def.radius + _swarm.radius_of(_add(Vector2(100, 100)))
	var inside: int = _add(_run.middle + Vector2(reach - 0.5, 0))
	var outside: int = _add(_run.middle - Vector2(reach + 0.5, 0))
	_to_on()
	_step()
	assert_bool(_is_hurt(inside)).is_true()
	assert_bool(_is_hurt(outside)).is_false()


func test_maw_warning_hurts_nobody() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	var i: int = _add(_run.middle)
	_machines.seconds = _run.clock.period - _run.clock.on - _run.clock.tell
	_step(_run.middle)
	assert_int(_run.clock.state).is_equal(MachineClock.State.TELL)
	assert_bool(_is_hurt(i)).is_false()
	assert_array(_machines.hurts).is_empty()


func test_maw_bites_you_once_and_spits_you_out() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	_to_on()
	for k: int in 5:
		_step(_run.middle + Vector2(10, 0))
	assert_array(_machines.hurts).is_equal([_run.def.player_damage])
	assert_vector(_machines.shove).is_equal(Vector2.RIGHT * _run.def.shove)


func test_maw_spares_you_when_only_your_edge_is_in_it() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	_to_on()
	_step(_run.middle + Vector2(_run.def.radius + 1.0, 0))
	assert_array(_machines.hurts).is_empty()


func test_machine_far_off_screen_hurts_no_creature() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	var i: int = _add(_run.middle)
	_to_on()
	_step(FAR, Rect2(5000, 5000, 960, 540))
	assert_bool(_is_hurt(i)).is_false()


func test_machine_kills_go_down_to_it() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	_add(_run.middle)
	_to_on()
	_step()
	_swarm.step(TICK, _grid, _still_field(), FAR, 9.0)
	assert_int(_swarm.deaths.size()).is_equal(1)
	var id: String = _shots.guns[_swarm.death_sources[0]]
	assert_str(RaidMachines.of_kill(id)).is_equal(MachineDef.MAW)
	assert_str(RaidMachines.of_kill("maw")).is_empty()


func _still_field() -> FlowField:
	var fields := FieldPair.new(_grid, GameData.raid().field_box())
	fields.build_now(RoomGrid.world_to_cell(FAR))
	return fields.ground


func test_machine_damage_grows_with_the_hulk() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	_swarm.health_scale = 3.0
	var i: int = _add(_run.middle, _brute)
	_to_on()
	_step()
	var lost: float = _swarm.full_health(i) - _swarm.health[i]
	assert_float(lost).is_equal_approx(_run.def.enemy_damage * 3.0, 0.1)


func test_hauler_hits_once_a_pass_and_a_brute_ends_up_beside_the_rail() -> void:
	_put(MachineDef.HAULER, Rect2i(1, 6, 28, 2))
	var i: int = _add(Vector2(400, _run.middle.y + 4.0), _brute)
	_to_on()
	while _run.is_on() or _run.clock.state == MachineClock.State.TELL:
		_step()
	var lost: float = _swarm.full_health(i) - _swarm.health[i]
	assert_float(lost).is_equal_approx(_run.def.enemy_damage, 0.1)
	assert_float(_swarm.health[i]).is_greater(0.0)
	assert_float(_swarm.positions[i].y).is_greater_equal(_run.area.end.y)


func test_hauler_throws_you_off_the_near_side() -> void:
	_put(MachineDef.HAULER, Rect2i(1, 6, 28, 2))
	var at := Vector2(100, _run.middle.y - 5.0)
	_to_on()
	for k: int in 40:
		_step(at)
	assert_array(_machines.hurts).is_equal([_run.def.player_damage])
	assert_vector(_machines.shove).is_equal(Vector2.UP * _run.def.shove)


func test_hauler_stops_both_kinds_of_bullet() -> void:
	_put(MachineDef.HAULER, Rect2i(1, 6, 28, 2))
	var gun: WeaponDef = GameData.weapon("rifle")
	_to_on()
	for k: int in 40:
		_step()
	var on_car: Vector2 = _run.danger().get_center()
	_shots.fire(on_car, Vector2.UP, gun, 0)
	_shots.fire(Vector2(800, 100), Vector2.UP, gun, 0)
	_enemy_shots.fire(on_car, Vector2.UP, 100.0, 5.0)
	_enemy_shots.fire(Vector2(800, 100), Vector2.UP, 100.0, 5.0)
	_step()
	assert_int(_shots.count).is_equal(1)
	assert_int(_enemy_shots.count).is_equal(1)
	assert_int(_shots.wall_hits.size()).is_equal(1)


func test_fire_pipe_burns_again_and_again_and_leaves_them_alight() -> void:
	_put(MachineDef.FIRE_PIPE, Rect2i(6, 6, 4, 1))
	var i: int = _add(_run.middle, _brute)
	_to_on()
	for k: int in 31: # Half a second: hits at 0, 0.1 ... 0.5.
		_step(_run.middle)
	var lost: float = _swarm.full_health(i) - _swarm.health[i]
	assert_float(lost).is_greater_equal(_run.def.enemy_damage * 5.0)
	assert_float(_swarm.status.burn[i]).is_greater(1.0)
	assert_int(_machines.hurts.size()).is_equal(2)


func test_coil_is_solid_and_nothing_else_is() -> void:
	_put(MachineDef.ARC_COIL, Rect2i(10, 6, 2, 2))
	assert_bool(_grid.is_solid(Vector2i(11, 7))).is_true()
	assert_bool(_grid.is_solid(Vector2i(12, 7))).is_false()
	_put(MachineDef.MAW, Rect2i(20, 6, 3, 3))
	assert_bool(_grid.is_solid(Vector2i(21, 7))).is_false()


func test_coil_jumps_from_body_to_body_and_stops_at_its_most() -> void:
	_put(MachineDef.ARC_COIL, Rect2i(3, 7, 2, 2))
	var edge: float = _run.middle.x + _run.def.radius
	for k: int in 18: # A line of brutes away from the ring, each in reach of the last.
		_add(Vector2(edge + k * 40.0, _run.middle.y), _brute)
	_to_on()
	for k: int in 3:
		_step()
	var in_ring: int = 0
	var hurt: int = 0
	for i: int in _swarm.count:
		in_ring += 1 if _run.reaches(_swarm.positions[i], _swarm.radius_of(i)) else 0
		hurt += 1 if _is_hurt(i) else 0
	assert_int(hurt).is_equal(in_ring + _run.def.most_jumps)


func test_coil_hits_you_only_inside_the_ring() -> void:
	_put(MachineDef.ARC_COIL, Rect2i(10, 6, 2, 2))
	_to_on()
	_step(_run.middle + Vector2(_run.def.radius + 1.0, 0))
	assert_array(_machines.hurts).is_empty()
	_step(_run.middle + Vector2(_run.def.radius - 1.0, 0))
	assert_array(_machines.hurts).is_equal([_run.def.player_damage])


func test_machine_cues_only_play_within_hearing() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	_to_on()
	_step(_run.middle + Vector2(RaidMachines.HEARING + 100.0, 0))
	assert_array(_machines.cues).is_empty()
	_to_on()
	_step()
	assert_array(_machines.cues).is_equal([&"maw_bite"])


func test_machine_words_count_each_kind() -> void:
	_put(MachineDef.MAW, Rect2i(10, 6, 3, 3))
	assert_str(_machines.words()).is_equal("maw:1")


func _boom() -> void:
	_put(MachineDef.BOOM, Rect2i(14, 7, 1, 1))


func test_boom_turns_once_in_five_seconds() -> void:
	_boom()
	assert_float(_run.def.period).is_equal(5.0)
	_step()
	var was: Vector2 = _run.arm()
	for k: int in roundi(_run.def.period * 0.5 / TICK):
		_step()
	assert_float(absf(was.angle_to(_run.arm()))).is_greater(PI - 0.05)


func test_boom_cuts_under_its_blades_and_not_by_the_post() -> void:
	_boom()
	_step()
	var out: Vector2 = _run.arm()
	assert_bool(_run.reaches(_run.middle + out * (_run.def.radius - 10.0), 0.0)).is_true()
	assert_bool(_run.reaches(_run.middle + out * (_run.def.inner * 0.5), 0.0)).is_false()
	assert_bool(_run.reaches(_run.middle - out * (_run.def.radius - 10.0), 0.0)).is_false()


func test_boom_hurts_a_creature_once_a_pass() -> void:
	_boom()
	_step()
	var i: int = _add(_run.middle + _run.arm() * 140.0, _brute)
	_step()
	var once: float = _swarm.health[i]
	assert_float(once).is_less(_swarm.full_health(i))
	_step()
	assert_float(_swarm.health[i]).is_equal(once)


func test_boom_hurts_you_once_a_pass() -> void:
	_boom()
	_step()
	var at: Vector2 = _run.middle + _run.arm() * 140.0
	_step(at)
	_step(at)
	assert_int(_machines.hurts.size()).is_equal(1)


func test_boom_mows_plants_under_its_blades() -> void:
	_boom()
	_step()
	var cell: Vector2i = RoomGrid.world_to_cell(_run.middle + _run.arm() * 140.0)
	_machines.greenery = Greenery.new()
	_machines.greenery.plants = RaidPlants.new(GameData.plants(), [cell], 1)
	_step()
	assert_bool(_machines.greenery.plants.has(cell)).is_false()


func test_boom_post_is_solid() -> void:
	_boom()
	assert_bool(_grid.is_solid(Vector2i(14, 7))).is_true()
