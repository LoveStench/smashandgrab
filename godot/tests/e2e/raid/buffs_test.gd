extends GdUnitTestSuite
## Raid buffs carried in through the run kit (D3, Draft 34; since Draft 50
## they drop in the raid or, later, come from the Spacers): each starter buff
## changes exactly its own number for the whole raid, and the HUD lists them.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ROWS: Array[String] = ["##########", "#..P.....#", "#........#", "##########"]

var _runner: GdUnitSceneRunner


func after_test() -> void:
	get_tree().paused = false


func _raid(buff_ids: Array) -> RaidLevel:
	var kit := RunKit.new()
	kit.weapon_ids[0] = "rifle"
	kit.buffs = RunBuffs.new(GameData.buffs(), 3, 3)
	for id: Variant in buff_ids:
		kit.buffs.add(str(id))
	var level: RaidLevel = auto_free(LEVEL.instantiate())
	level.rows_override = PackedStringArray(ROWS)
	level.place_sleepers = false
	level.write_run_log = false
	level.arrivals = false
	level.run_kit = kit
	_runner = scene_runner(level)
	return level


func _plain() -> RaidLevel:
	return _raid([])


func test_buffs_none_leave_every_stat_alone() -> void:
	var level: RaidLevel = _plain()
	assert_float(level.projectiles.damage_scale).is_equal(1.0)
	assert_float(level.player.armament.fire_rate_scale).is_equal(1.0)
	assert_float(level.player.state.speed_scale).is_equal(1.0)
	assert_float(level.player.state.max_health()).is_equal(level.player.state.def.max_health)
	assert_str(level.hud().buffs_text()).is_empty()


func test_buffs_damage_scales_shots() -> void:
	var level: RaidLevel = _raid(["damage_up", "damage_up"])
	assert_float(level.projectiles.damage_scale).is_equal_approx(1.2, 0.0001)


func test_buffs_fire_rate_scales_the_armament() -> void:
	var level: RaidLevel = _raid(["fire_rate_up"])
	assert_float(level.player.armament.fire_rate_scale).is_equal_approx(1.1, 0.0001)


func test_buffs_move_speed_scales_walking() -> void:
	var level: RaidLevel = _raid(["move_speed_up"])
	assert_float(level.player.state.speed_scale).is_equal_approx(1.08, 0.0001)


func test_buffs_magnet_widens_the_pickup_radius() -> void:
	var before: float = _plain().loot.magnet_bonus
	var level: RaidLevel = _raid(["magnet_up"])
	var base: float = level.loot.rules.magnet_radius
	assert_float(level.loot.magnet_bonus - before).is_equal_approx(base * 0.25, 0.001)


func test_buffs_max_health_starts_the_raid_full_at_the_new_max() -> void:
	var level: RaidLevel = _raid(["max_health_up"])
	var expected: float = level.player.state.def.max_health + 15.0
	assert_float(level.player.state.health).is_equal(expected)


func test_buffs_oxygen_adds_seconds() -> void:
	var base: float = _plain().run.oxygen.seconds_left
	var level: RaidLevel = _raid(["oxygen_up"])
	assert_float(level.run.oxygen.seconds_left - base).is_equal_approx(20.0, 0.05)


func test_buffs_hud_lists_them_oldest_first() -> void:
	var level: RaidLevel = _raid(["oxygen_up", "damage_up"])
	assert_str(level.hud().buffs_text()).is_equal("BUFFS  OXYGEN +20 s  DMG +10%")
