extends GdUnitTestSuite
## Draft 53: every gun in data fires from the trigger, plays its cue and hurts
## what it is aimed at.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ROWS: Array[String] = [
	"##############",
	"#............#",
	"#..P.........#",
	"#............#",
	"##############",
]
const HOLD_TICKS := 200
## The guns are shared between the two tests, every other one each.
const STEP := 2

var _runner: GdUnitSceneRunner
var _cues: Array[StringName] = []


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record)


func after_test() -> void:
	Input.action_release("fire")
	CueBus.cue.disconnect(_record)
	Session.reset()


func _record(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _raid(gun: String) -> RaidLevel:
	var kit := RunKit.new()
	kit.weapon_ids = [gun, ""]
	var level: RaidLevel = auto_free(LEVEL.instantiate())
	level.rows_override = PackedStringArray(ROWS)
	level.place_sleepers = false
	level.write_run_log = false
	level.arrivals = false
	level.drop_buffs = false
	level.invulnerable = true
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


## Fires every `STEP`th gun in data, from `from`.
func _fire_guns(from: int) -> void:
	var files: PackedStringArray = DirAccess.get_files_at("res://data/weapons")
	for k: int in range(from, files.size(), STEP):
		var id: String = files[k].get_basename()
		_cues.clear()
		var level: RaidLevel = _raid(id)
		await _ticks(2)
		var gun: WeaponDef = GameData.weapon(id)
		# A grenade flies over creatures and bursts at the end of its range.
		var at := Vector2(gun.max_range if gun.flies_over else 46.0, 0)
		_dummy(level, at)
		_aim(level, at)
		Input.action_press("fire")
		var left: int = HOLD_TICKS
		while left > 0 and (level.swarm.count == 0 or level.swarm.health[0] >= 5000.0):
			await _ticks(1)
			left -= 1
		Input.action_release("fire")
		var cue := StringName(gun.fire_cue)
		assert_bool(_cues.has(cue)).override_failure_message("%s: no %s" % [id, cue]).is_true()
		assert_int(left).override_failure_message("%s hurt nothing" % id).is_greater(0)
		level.queue_free()
		await _ticks(1)


func test_every_gun_first_half_fires_its_cue_and_hurts() -> void:
	await _fire_guns(0)


func test_every_gun_second_half_fires_its_cue_and_hurts() -> void:
	await _fire_guns(1)
