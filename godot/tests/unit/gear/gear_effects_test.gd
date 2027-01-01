extends GdUnitTestSuite
## What each build line on worn gear does (Draft 76).

const PLAYER := Vector2(600, 400)
const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _field: FlowField
var _swarm: SwarmSim
var _rig: GunRig
var _state: PlayerState
var _melee: MeleeAttack
var _gear: RaidGear
var _effects: GearEffects


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_field = FlowField.new(_grid)
	_swarm = SwarmSim.new(TestDefs.enemy({ "max_health": 100.0 }), 64, _grid.size_pixels())
	_rig = GunRig.new(ProjectileSim.new(320), 1)
	_state = PlayerState.new(GameData.player())
	_melee = MeleeAttack.new(TestDefs.melee({ "damage": 10.0, "cooldown": 0.5, "reach": 40.0 }))


func _wear(stats: Dictionary) -> void:
	var worn := GearStats.new()
	for stat: String in stats:
		worn.add(stat, stats[stat])
	_gear = RaidGear.new(worn, GearRules.new())
	_effects = GearEffects.new(_gear)
	_effects.put_on(_melee, _swarm.status)


func _spawn(at: Vector2) -> int:
	var i: int = _swarm.spawn(at)
	_swarm.reindex()
	return i


## One tick with the player `dashing` or not.
func _step(dashing: bool = false) -> void:
	_state._dash_time = 1.0 if dashing else 0.0
	_gear.tick(TICK, dashing)
	_effects.step(TICK, _rig, _swarm, PLAYER, _state)


## The dead are taken out of the swarm.
func _bury() -> void:
	_swarm.step(TICK, _grid, _field, Vector2(60, 60), 9.0)


func test_long_arm_reaches_further() -> void:
	_wear({ })
	_spawn(PLAYER + Vector2(62, 0))
	assert_int(_melee.targets(_swarm, PLAYER, Vector2.RIGHT).size()).is_equal(0)
	_wear({ "reach": 0.5 })
	assert_int(_melee.targets(_swarm, PLAYER, Vector2.RIGHT).size()).is_equal(1)


func test_follow_through_shortens_the_wait_only_on_a_kill() -> void:
	_wear({ "again": 0.5 })
	_spawn(PLAYER + Vector2(20, 0))
	_melee.swing(_swarm, PLAYER, Vector2.RIGHT)
	_melee.tick(0.3)
	assert_bool(_melee.is_ready()).is_false()
	_melee.tick(0.3)
	_swarm.health[0] = 1.0
	_melee.swing(_swarm, PLAYER, Vector2.RIGHT)
	assert_int(_melee.kills).is_equal(1)
	_melee.tick(0.3)
	assert_bool(_melee.is_ready()).is_true()


func test_follow_through_never_beats_the_quickest_swing() -> void:
	_wear({ "again": 5.0 })
	_spawn(PLAYER + Vector2(20, 0))
	_swarm.health[0] = 1.0
	_melee.swing(_swarm, PLAYER, Vector2.RIGHT)
	_melee.tick(MeleeAttack.QUICKEST * 0.5)
	assert_bool(_melee.is_ready()).is_false()


func test_riposte_fires_each_cut_bullet() -> void:
	var cut := PackedVector2Array([PLAYER, PLAYER + Vector2(10, 0)])
	_wear({ })
	_effects.send_back(cut, Vector2.RIGHT, _rig)
	assert_int(_rig.shots.count).is_equal(0)
	_wear({ "riposte": 20.0 })
	_effects.send_back(cut, Vector2.RIGHT, _rig)
	assert_int(_rig.shots.count).is_equal(2)
	assert_array(_effects.cues).contains([&"shot_return"])


func test_slash_cues_for_kills_guard_and_healing() -> void:
	_wear({ "again": 0.2, "guard": 0.1, "drink": 0.3 })
	assert_float(_effects.on_slash(_rig, PLAYER, 0, 0)).is_equal(0.0)
	assert_array(_effects.cues).is_empty()
	assert_float(_effects.on_slash(_rig, PLAYER, 3, 1)).is_equal_approx(0.3, 0.0001)
	assert_array(_effects.cues).contains([&"slash_quick", &"guard_up", &"slash_drink"])


func test_kindling_lights_what_your_shots_hit_but_not_what_effects_hit() -> void:
	_wear({ "light": 1.0 })
	var i: int = _spawn(PLAYER)
	var effect := WeaponDef.new()
	effect.is_effect = true
	_swarm.status.struck(i, effect, 0, PLAYER)
	assert_float(_swarm.status.burn[i]).is_equal(0.0)
	_swarm.status.struck(i, GameData.weapon("smg"), 0, PLAYER)
	assert_float(_swarm.status.burn[i]).is_greater(0.0)
	_step()
	assert_array(_effects.cues).contains([&"fire_catch"])


func test_hotter_and_slow_roast_change_every_fire() -> void:
	_wear({ "hot": 1.0, "long": 0.5 })
	var i: int = _spawn(PLAYER)
	_swarm.status.afflict(i, TestDefs.weapon({ "burn_dps": 8.0, "burn_seconds": 2.0 }), 0)
	assert_float(_swarm.status.burn[i]).is_equal_approx(3.0, 0.0001)
	for k: int in 16:
		_swarm.status.step(TICK, _swarm, _grid)
	assert_float(_swarm.health[i]).is_equal_approx(96.0, 0.01)


func test_ignite_keeps_the_hotter_fire() -> void:
	_wear({ })
	var i: int = _spawn(PLAYER)
	_swarm.status.ignite(i, 16.0, 4.0, 0)
	_swarm.status.ignite(i, 7.0, 2.0, 0)
	assert_float(_swarm.status.burn[i]).is_equal(4.0)
	assert_float(_swarm.status._burn_dps[i]).is_equal(16.0)


func test_dry_tinder_hurts_only_burning_creatures_more() -> void:
	_wear({ "fuel": 0.5 })
	var i: int = _spawn(PLAYER)
	_swarm.damage(i, 10.0)
	assert_float(_swarm.health[i]).is_equal(90.0)
	_swarm.status.ignite(i, 1.0, 5.0, 0)
	_swarm.damage(i, 10.0)
	assert_float(_swarm.health[i]).is_equal(75.0)


func test_wildfire_jumps_to_the_nearest_not_burning() -> void:
	_wear({ "spread": 1.0 })
	_spawn(PLAYER)
	var near: int = _swarm.ids[_spawn(PLAYER + Vector2(50, 0))]
	_spawn(PLAYER + Vector2(300, 0))
	_swarm.status.ignite(0, 5.0, 2.0, 0)
	_swarm.damage(0, 999.0)
	_bury()
	assert_float(_swarm.status.burn[_swarm.index_of_id(near)]).is_greater(0.0)
	_step()
	assert_array(_effects.cues).contains([&"fire_jump"])
	assert_int(_swarm.status.fire_jumps.size()).is_equal(0)


func test_flashpoint_blows_up_only_the_burning_dead() -> void:
	_wear({ "pop": 6.0 })
	_spawn(PLAYER)
	_spawn(PLAYER + Vector2(200, 0))
	_swarm.status.ignite(0, 5.0, 2.0, 0)
	_swarm.damage(0, 999.0)
	_swarm.damage(1, 999.0)
	_bury()
	_step()
	assert_int(_rig.shots.blasts.size()).is_equal(1)
	assert_float(_rig.shots.blast_enemy_damage[0]).is_equal(6.0)
	assert_float(_rig.shots.blast_player_damage[0]).is_equal(0.0)
	assert_str(_rig.shots.blast_cues[0]).is_equal("fire_pop")


func test_flashpoint_a_burning_crowd_is_capped_each_tick() -> void:
	_wear({ "pop": 6.0, "spread": 1.0 })
	for k: int in 60:
		_swarm.status.ignite(_spawn(PLAYER + Vector2(k, 0)), 5.0, 2.0, 0)
		_swarm.damage(k, 999.0)
	_bury()
	_step()
	assert_int(_rig.shots.blasts.size()).is_equal(GearEffects.MOST_POPS)
	assert_int(_swarm.status.burnt_at.size()).is_equal(0)


func test_ram_hits_each_creature_once_a_dash() -> void:
	_wear({ "ram": 15.0 })
	_spawn(PLAYER + Vector2(10, 0))
	_step(true)
	_step(true)
	assert_float(_swarm.health[0]).is_equal(85.0)
	_step(false)
	_step(true)
	assert_float(_swarm.health[0]).is_equal(70.0)
	assert_array(_effects.cues).contains([&"pick_ram"])


func test_second_wind_a_kill_after_a_dash_brings_the_next_closer() -> void:
	_wear({ "wind": 1.0 })
	_state.try_dash(Vector2.RIGHT)
	assert_int(_state.dashes).is_equal(0)
	_step(true)
	assert_int(_state.dashes).is_equal(0)
	_swarm.deaths = PackedVector2Array([PLAYER])
	_step(false)
	assert_int(_state.dashes).is_equal(1)
	assert_array(_effects.cues).contains([&"dash_ready"])


func test_second_wind_does_nothing_long_after_a_dash() -> void:
	_wear({ "wind": 1.0 })
	_state.try_dash(Vector2.RIGHT)
	_swarm.deaths = PackedVector2Array([PLAYER])
	_step(false)
	assert_int(_state.dashes).is_equal(0)


func test_afterburner_leaves_fire_that_hurts() -> void:
	_wear({ "trail": 24.0 })
	_spawn(PLAYER)
	_step(true)
	assert_int(_rig.puddles.count()).is_equal(1)
	assert_array(_effects.cues).contains([&"pick_fire"])
	for k: int in 60:
		_rig.puddles.step(TICK, _swarm, _rig.shots)
	assert_float(_swarm.health[0]).is_between(70.0, 82.0)


func test_hard_landing_blasts_once_when_the_dash_ends() -> void:
	_wear({ "thump": 18.0 })
	_step(true)
	assert_int(_rig.shots.blasts.size()).is_equal(0)
	_step(false)
	_step(false)
	assert_int(_rig.shots.blasts.size()).is_equal(1)
	assert_str(_rig.shots.blast_cues[0]).is_equal("dash_land")


func test_no_lines_does_nothing() -> void:
	_wear({ })
	_spawn(PLAYER)
	_swarm.status.ignite(0, 5.0, 2.0, 0)
	_step(true)
	_swarm.damage(0, 999.0)
	_bury()
	_step(false)
	assert_array(_effects.cues).is_empty()
	assert_int(_rig.shots.blasts.size() + _rig.puddles.count() + _swarm.status.burnt_at.size()).is_equal(
		0
	)


func _charge_right() -> void:
	_state.dash_direction = Vector2.RIGHT
	_step(true)


func test_barrel_hurts_each_once_and_throws_it_ahead() -> void:
	_wear({ "barrel": 30.0 })
	var i: int = _spawn(PLAYER + Vector2(20, 0))
	_charge_right()
	_charge_right()
	assert_float(_swarm.health[i]).is_equal_approx(70.0, 0.01)
	assert_array(_effects.cues).contains([&"pick_ram"])
	_bury()
	assert_float(_swarm.positions[i].x).is_greater(PLAYER.x + 20.0)


func test_barrel_body_hits_the_next_one_only_with_the_whole_set() -> void:
	for whole: bool in [false, true]:
		before_test()
		_wear({ "barrel": 120.0, "charge": 1.0 } if whole else { "barrel": 120.0 })
		_spawn(PLAYER + Vector2(20, 0))
		var far: int = _spawn(PLAYER + Vector2(120, 0))
		for k: int in 30:
			_charge_right()
		assert_bool(_swarm.health[far] < 100.0).is_equal(whole)
		assert_bool(_effects.cues.has(&"barrel_body")).is_equal(whole)
		assert_array(_effects.barrel.bodies).is_empty()


func test_barrel_never_has_more_bodies_than_its_cap() -> void:
	_wear({ "barrel": 120.0, "charge": 1.0 })
	for k: int in 40:
		_spawn(PLAYER + Vector2.from_angle(k) * 20.0)
	_charge_right()
	assert_int(_effects.barrel.bodies.size()).is_less_equal(Barrel.MOST)


func test_barrel_body_stops_at_a_wall() -> void:
	_wear({ "barrel": 120.0, "charge": 1.0 })
	_effects.barrel.grid = TestDefs.open_grid(20, 40)
	_spawn(PLAYER + Vector2(20, 0))
	var behind: int = _spawn(PLAYER + Vector2(150, 0))
	for k: int in 30:
		_charge_right()
	assert_float(_swarm.health[behind]).is_equal(100.0)
