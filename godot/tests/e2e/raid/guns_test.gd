extends GdUnitTestSuite
## Draft 53 in the raid: winding up, feeding, stuck bolts and gadgets play their
## cues, and worn gear does its work. every_gun_test.gd fires each gun.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ROWS: Array[String] = [
	"##############",
	"#............#",
	"#..P.........#",
	"#............#",
	"##############",
]

var _runner: GdUnitSceneRunner
var _cues: Array[StringName] = []


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record)


func after_test() -> void:
	Input.action_release("fire")
	Input.action_release("dash")
	Input.action_release("melee")
	CueBus.cue.disconnect(_record)
	Session.reset()


func _record(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _raid(
	gun: String,
	gear: Array[String] = [],
	safe: bool = true,
	lines: Array[String] = [],
) -> RaidLevel:
	var kit := RunKit.new()
	kit.weapon_ids = [gun, ""]
	kit.gear.resize(GearRules.WORN_SLOTS)
	for id: String in gear:
		var place: int = GearRules.PIECES.find(GameData.catalog().item(id).gear_slot)
		var piece: PodSlot = PodSlot.make(1, id, 1)
		piece.buffs = PackedStringArray(lines)
		kit.gear[place if place >= 0 else GearRules.PIECES.size()] = piece
	var level: RaidLevel = auto_free(LEVEL.instantiate())
	level.rows_override = PackedStringArray(ROWS)
	level.place_sleepers = false
	level.write_run_log = false
	level.arrivals = false
	level.drop_buffs = false
	level.invulnerable = safe
	level.run_kit = kit
	_runner = scene_runner(level)
	return level


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _aim(level: RaidLevel, offset: Vector2) -> void:
	var screen: Vector2 = level.player.get_global_transform_with_canvas().origin
	level.player._mouse_screen = screen + offset


## A tough creature that stands still in front of the player.
func _dummy(level: RaidLevel, offset: Vector2) -> int:
	var i: int = level.spawn_enemy(level.player.position + offset, "brute")
	level.swarm.health[i] = 5000.0
	level.swarm.status.slow(i, 0.0, 999.0)
	return i


func test_minigun_and_rail_lance_play_their_wind_up() -> void:
	var cues := { "minigun": &"minigun_spin", "rail_lance": &"rail_charge" }
	for id: String in cues:
		_raid(id)
		await _ticks(2)
		Input.action_press("fire")
		await _ticks(4)
		Input.action_release("fire")
		assert_array(_cues).contains([cues[id]])


func test_flesh_gun_grows_and_says_so_after_enough_kills() -> void:
	var level: RaidLevel = _raid("maw")
	await _ticks(2)
	for k: int in 8:
		var i: int = level.spawn_enemy(level.player.position + Vector2(30, -14 + k * 4))
		level.swarm.health[i] = 1.0
	_aim(level, Vector2(60, 0))
	Input.action_press("fire")
	await _ticks(20)
	Input.action_release("fire")
	assert_int(level.rig.fed.stage()).is_greater(1)
	assert_array(_cues).contains([&"gun_fed"])


func test_gadget_cues_reach_the_bus() -> void:
	var wanted := {
		"mine_layer": &"mine_set",
		"drop_turret": &"turret_set",
		"tar_gun": &"puddle_splat",
		"harpoon_cannon": &"bolt_stick",
	}
	for id: String in wanted:
		_cues.clear()
		var level: RaidLevel = _raid(id)
		await _ticks(2)
		_dummy(level, Vector2(80, 0))
		_aim(level, Vector2(80, 0))
		Input.action_press("fire")
		await _ticks(6)
		Input.action_release("fire")
		await _ticks(70)
		assert_array(_cues).override_failure_message(id).contains([wanted[id]])
		level.queue_free()
		await _ticks(1)


func test_turret_fire_nail_and_plague_cues_reach_the_bus() -> void:
	var level: RaidLevel = _raid("smg")
	await _ticks(2)
	_dummy(level, Vector2(120, 0))
	level.rig.gadgets.add(
		level.player.position + Vector2(40, 0),
		GameData.weapon("drop_turret"),
		level.projectiles,
	)
	await _ticks(40)
	assert_array(_cues).contains([&"turret_fire"])
	var i: int = level.spawn_enemy(level.player.position + Vector2(250, 20))
	level.swarm.health[i] = 500.0
	level.projectiles.fire(
		level.player.position + Vector2(200, 20),
		Vector2.RIGHT,
		GameData.weapon("nailgun"),
		0,
	)
	await _ticks(40)
	assert_array(_cues).contains([&"nail_pin"])
	for k: int in 2:
		level.spawn_enemy(level.player.position + Vector2(200, -30 + k * 20))
	await _ticks(1)
	var last: int = level.swarm.count - 1
	level.swarm.status.afflict(last, GameData.weapon("plague_darts"), 0)
	level.swarm.damage(last, 9999.0)
	await _ticks(3)
	assert_array(_cues).contains([&"plague_jump"])


func test_gear_stats_reach_the_player() -> void:
	var plain: RaidLevel = _raid("smg")
	var air: float = plain.run.oxygen.seconds_left
	var level: RaidLevel = _raid("smg", ["helmet_epic", "boots_epic", "gauntlets_epic"])
	assert_float(level.run.oxygen.seconds_left).is_equal_approx(air + 30.0, 0.1)
	assert_float(level.player.state.dash_scale).is_equal_approx(1.3, 0.0001)
	assert_float(level.player.armament.fire_rate_scale).is_equal_approx(1.08, 0.0001)


func test_spare_heart_saves_you_once_with_its_cue() -> void:
	var level: RaidLevel = _raid("smg", ["heart_epic"], false)
	await _ticks(2)
	level._hurt(9999.0, "swarm")
	assert_bool(level.player.state.is_dead()).is_false()
	assert_float(level.player.state.health).is_greater(0.0)
	await _ticks(2)
	assert_array(_cues).contains([&"spare_heart"])
	await _ticks(100)
	level._hurt(9999.0, "swarm")
	assert_bool(level.player.state.is_dead()).is_true()


func test_adrenal_gland_adds_damage_after_a_dash() -> void:
	var level: RaidLevel = _raid("smg", ["adrenal_epic"])
	await _ticks(2)
	var before: float = level.projectiles.damage_scale
	Input.action_press("dash")
	await _ticks(3)
	Input.action_release("dash")
	assert_float(level.projectiles.damage_scale).is_greater(before)
	assert_array(_cues).contains([&"adrenal_rush"])
	await _ticks(100)
	assert_float(level.projectiles.damage_scale).is_equal_approx(before, 0.0001)


func test_a_dash_build_blasts_and_leaves_fire_in_the_raid() -> void:
	var level: RaidLevel = _raid("smg", ["boots_epic"], true, ["oxygen", "thump", "trail"])
	await _ticks(2)
	Input.action_press("dash")
	await _ticks(3)
	Input.action_release("dash")
	assert_int(level.rig.puddles.count()).is_greater(0)
	await _ticks(20)
	assert_array(_cues).contains([&"pick_fire", &"dash_land"])


func test_a_melee_build_slashes_harder_in_the_raid() -> void:
	var level: RaidLevel = _raid("smg", ["gauntlets_epic"], true, ["oxygen", "cut", "guard"])
	level.swarm.spawn(level.player.position + Vector2(30, 0), 0, false)
	level.swarm.health[0] = 500.0
	level.swarm.reindex()
	_aim(level, Vector2(60, 0))
	Input.action_press("melee")
	await _ticks(3)
	Input.action_release("melee")
	var hit: float = level.player.melee.def.damage * 1.6
	assert_float(level.swarm.health[0]).is_equal_approx(500.0 - hit, 0.01)
	assert_array(_cues).contains([&"guard_up"])


func test_static_nerve_shocks_what_is_near_when_hurt() -> void:
	var level: RaidLevel = _raid("smg", ["nerve_epic"], false)
	await _ticks(2)
	var i: int = _dummy(level, Vector2(60, 0))
	level._hurt(5.0, "swarm")
	await _ticks(3)
	assert_float(level.swarm.health[i]).is_less(5000.0)
	assert_array(_cues).contains([&"static_shock"])
