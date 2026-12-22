extends GdUnitTestSuite
## Stage 8 in the raid: owned upgrades and run-start buffs reach the player,
## kills reach the quests, and the wheel switches weapon.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ROWS: Array[String] = ["##########", "#..P.....#", "#........#", "##########"]

var _runner: GdUnitSceneRunner
var _cues: Array[StringName] = []


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record)


func after_test() -> void:
	CueBus.cue.disconnect(_record)
	Session.reset()


func _record(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _kit(effects: Dictionary = { }) -> RunKit:
	var kit := RunKit.new()
	kit.weapon_ids = ["smg", "shotgun"]
	kit.stims = 9
	kit.upgrades = Upgrades.new()
	for effect: String in effects:
		kit.upgrades.add(TestProgress.node(effect, 1, effect, effects[effect]))
	return kit


func _raid(kit: RunKit) -> RaidLevel:
	var level: RaidLevel = auto_free(LEVEL.instantiate())
	level.rows_override = PackedStringArray(ROWS)
	level.place_sleepers = false
	level.write_run_log = false
	level.arrivals = false
	level.invulnerable = true
	level.run_kit = kit
	_runner = scene_runner(level)
	return level


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func test_upgrades_reach_the_raid_and_never_its_defs() -> void:
	var plain: RaidLevel = _raid(_kit())
	var air: float = plain.run.oxygen.seconds_left
	var magnet: float = plain.loot.magnet_bonus
	var stims: int = plain.consumables.stims
	var level: RaidLevel = _raid(
		_kit(
			{
				"max_health": 25.0,
				"oxygen": 30.0,
				"magnet": 24.0,
				"stim_cap": 1.0,
				"stim_heal": 0.2,
			}
		)
	)
	var base: PlayerDef = GameData.player()
	assert_float(level.player.state.health).is_equal(base.max_health + 25.0)
	assert_float(level.player.state.def.max_health).is_equal(base.max_health)
	assert_float(level.run.oxygen.seconds_left).is_equal_approx(air + 30.0, 0.1)
	assert_float(level.loot.magnet_bonus).is_equal(magnet + 24.0)
	assert_int(level.consumables.stims).is_equal(stims + 1)
	assert_float(level.kit.heal_scale).is_equal_approx(1.2, 0.0001)


func test_start_buffs_add_to_found_buffs_on_their_own_line() -> void:
	var kit: RunKit = _kit()
	kit.start_buffs = RunBuffs.new(GameData.buffs(), 1, 1)
	kit.start_buffs.add("damage_up")
	kit.buffs = RunBuffs.new(GameData.buffs(), 3, 3)
	kit.buffs.add("damage_up")
	var level: RaidLevel = _raid(kit)
	assert_float(level.projectiles.damage_scale).is_equal_approx(1.2, 0.0001)
	assert_str(level.hud().start_buffs_text()).contains("RUN START")
	assert_int(level.buffs.stack_count()).is_equal(1)


func test_kill_meets_a_quest_in_the_raid_and_says_so() -> void:
	var profile: Profile = TestProgress.profile()
	var quest: SideQuestDef = TestProgress.quest({ "kind": "kill", "count": 1, "weapon": "smg" })
	profile.quests[quest.id] = QuestRules.ACTIVE
	var kit: RunKit = _kit()
	kit.tracker = QuestTracker.new(profile, [quest], RunFacts.new())
	var level: RaidLevel = _raid(kit)
	await _ticks(2)
	var i: int = level.spawn_enemy(level.player.position + Vector2(80, 0))
	level.swarm.health[i] = 1.0
	level.projectiles.fire(level.player.position, Vector2.RIGHT, GameData.weapon("smg"), 0)
	await _ticks(20)
	assert_int(kit.tracker.progress_of(quest)).is_equal(1)
	assert_array(_cues).contains([&"quest_progress"])
	assert_str(level.hud().message_text()).contains("QUEST READY")


func test_wheel_switches_weapon_once_per_flick() -> void:
	var level: RaidLevel = _raid(_kit())
	await _ticks(2)
	for k: int in 3:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await _ticks(3)
	assert_int(level.player.armament.active).is_equal(1)
	assert_array(_cues).contains([&"weapon_swap"])
	await _ticks(20)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _ticks(3)
	assert_int(level.player.armament.active).is_equal(0)


func _wheel(button: MouseButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()
