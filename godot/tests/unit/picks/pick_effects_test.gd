extends GdUnitTestSuite
## What each power-up does (Draft 68).

const PLAYER := Vector2(600, 400)

var _grid: RoomGrid
var _swarm: SwarmSim
var _rig: GunRig
var _picks: RunPicks
var _effects: PickEffects


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_swarm = SwarmSim.new(TestDefs.enemy({ "max_health": 100.0 }), 64, _grid.size_pixels())
	_rig = GunRig.new(ProjectileSim.new(320), 1)
	_picks = RunPicks.new(GameData.picks(), 1)
	_effects = PickEffects.new(_picks, 2)


func _spawn(at: Vector2) -> int:
	var i: int = _swarm.spawn(at)
	_swarm.reindex()
	return i


func _step(dashing: bool = false, bits: int = 0, health: float = 1.0) -> void:
	_effects.step(_rig, _swarm, _grid, PLAYER, dashing, bits, health)


func test_pick_effects_hot_heels_dash_leaves_fire() -> void:
	_step(true)
	assert_int(_rig.puddles.count()).is_equal(0)
	_picks.add("hot_heels")
	_step(true)
	assert_int(_rig.puddles.count()).is_equal(1)


func test_pick_effects_live_wire_arcs_on_the_right_hit() -> void:
	_picks.add("live_wire")
	_spawn(PLAYER + Vector2(60, 0))
	for k: int in _picks.rules.pick("live_wire").every - 1:
		_rig.shots.enemy_hits.append(PLAYER)
	_step()
	assert_float(_swarm.health[0]).is_equal(100.0)
	_rig.shots.enemy_hits = PackedVector2Array([PLAYER])
	_step()
	assert_float(_swarm.health[0]).is_less(100.0)


func test_pick_effects_return_to_sender_fires_each_cut_bullet() -> void:
	var cut := PackedVector2Array([PLAYER, PLAYER + Vector2(10, 0)])
	_effects.send_back(cut, Vector2.RIGHT, _rig, _swarm)
	assert_int(_rig.shots.count).is_equal(0)
	_picks.add("return_to_sender")
	_effects.send_back(cut, Vector2.RIGHT, _rig, _swarm)
	assert_int(_rig.shots.count).is_equal(2)
	assert_float(_effects.cut_bonus()).is_greater(0.0)


func test_pick_effects_chain_reaction_blows_up_every_seventh_kill() -> void:
	_picks.add("chain_reaction")
	for k: int in _picks.rules.pick("chain_reaction").every:
		assert_int(_rig.shots.blasts.size()).is_equal(0)
		_kill_one()
	assert_int(_rig.shots.blasts.size()).is_equal(1)
	assert_float(_rig.shots.blast_player_damage[0]).is_equal(0.0)


func test_pick_effects_bone_splinters_leave_shots_for_the_gun() -> void:
	_picks.add("bone_splinters")
	for k: int in 200:
		_kill_one()
	assert_int(_rig.shots.count).is_greater(0)
	assert_int(_rig.shots.capacity - _rig.shots.count).is_greater_equal(PickEffects.SHOTS_KEPT)


func test_pick_effects_nothing_to_lose_only_at_low_health() -> void:
	_picks.add("nothing_to_lose")
	_step(false, 0, 0.9)
	assert_float(_effects.rage_bonus()).is_equal(0.0)
	_step(false, 0, 0.2)
	assert_bool(_effects.changed).is_true()
	assert_float(_effects.rage_bonus()).is_greater(0.0)
	_step(false, 0, 0.9)
	assert_float(_effects.rage_bonus()).is_equal(0.0)


func test_pick_effects_cash_back_heals_for_bits_found_not_spent() -> void:
	var every: int = _picks.rules.pick("cash_back").every
	_step(false, 50)
	_picks.add("cash_back")
	_step(false, 50 + every)
	assert_float(_effects.take_health()).is_equal(_picks.amount("cash_back"))
	_step(false, 0)
	_step(false, every - 1)
	assert_float(_effects.take_health()).is_equal(0.0)


func test_pick_effects_shoulder_charge_hits_each_once_a_dash() -> void:
	_picks.add("shoulder_charge")
	_spawn(PLAYER + Vector2(20, 0))
	_step(true)
	var after: float = _swarm.health[0]
	assert_float(after).is_less(100.0)
	_step(true)
	assert_float(_swarm.health[0]).is_equal(after)
	_step(false)
	_step(true)
	assert_float(_swarm.health[0]).is_less(after)


func _kill_one() -> void:
	_swarm.deaths = PackedVector2Array([PLAYER])
	_swarm.death_directions = PackedVector2Array([Vector2.RIGHT])
	_step()
	_swarm.clear_deaths()
