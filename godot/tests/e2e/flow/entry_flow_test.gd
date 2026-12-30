extends GdUnitTestSuite
## The launch in the game flow (Draft 50): LAUNCH on the mothership (S2 as
## before), then the ram into the chosen hulk, then the raid opening on the
## insertion with an empty set of buffs to fill. Saves go to a scratch
## folder; the launch's timings are cut short.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const CORRIDOR: Array[String] = [
	"#############################",
	"#.......#...................#",
	"#..P....D................O..#",
	"#.......D...................#",
	"#.......#...................#",
	"#############################",
]

var _runner: GdUnitSceneRunner
var _main: Main
var _root: String
var _cues: Array[StringName] = []


func before_test() -> void:
	_cues.clear()
	Session.reset()
	_root = SaveScratch.make()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	get_tree().paused = false
	Session.reset()
	SaveScratch.remove(_root)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _corridor() -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.rows_override = PackedStringArray(CORRIDOR)
	level.place_sleepers = false
	level.invulnerable = true
	level.write_run_log = false
	return level


## A slot 1 profile with a rifle, Main at the mothership, the launch on.
func _start() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	Session.profile = profile
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.write_run_log = false
	_main.store = SaveStore.new(_root, GameData.catalog())
	_main.make_raid = _corridor
	_runner = scene_runner(_main)
	await _ticks(2)


## Launches; the launch comes up with short timings.
func _launch() -> EntryLevel:
	var loadout: Loadout = Loadout.default_for(
		Session.profile,
		_main.mothership_def,
		_main.player_def,
	)
	assert_bool(_main.launch(loadout)).is_true()
	await _ticks(2)
	var entry: EntryLevel = _main.entry()
	var def: EntryDef = entry.def
	def.clear_seconds = 0.05
	def.flight_seconds = 0.4
	def.warning_seconds = 0.05
	def.rush_seconds = 0.05
	def.impact_seconds = 0.05
	return entry


func test_entry_flow_launch_goes_to_the_entry() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	assert_int(_main.flow.state).is_equal(GameFlow.State.ENTRY)
	assert_object(entry).is_not_null()
	assert_bool(_main.store.load_profile(1).run_in_progress).is_true()


func test_entry_flow_finished_entry_opens_the_raid_on_the_insertion() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	await entry.finished
	await _ticks(2)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	var raid: RaidLevel = _main.raid()
	assert_bool(raid.insertion).is_true()
	assert_object(raid.intro).is_not_null()
	await _ticks(130)
	assert_array(_cues).contains([&"insertion_crash", &"insertion_land"])


func test_entry_flow_insertion_holds_the_raid_then_lands_at_the_start() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	await entry.finished
	await _ticks(2)
	var raid: RaidLevel = _main.raid()
	assert_bool(raid.intro.holding()).is_true()
	await _ticks(130)
	assert_bool(raid.intro.holding()).is_false()
	assert_vector(raid.player.position).is_equal(raid.layout.player_start)


## Draft 50: no buffs come out of the launch; the raid starts with empty
## slots that elites and nests fill.
func test_entry_flow_raid_starts_with_empty_buffs() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	await entry.finished
	await _ticks(2)
	var raid: RaidLevel = _main.raid()
	assert_object(raid.buffs).is_not_null()
	assert_bool(raid.buffs.is_empty()).is_true()
	assert_object(_main.run_kit.buffs).is_same(raid.buffs)
	assert_float(raid.player.state.max_health()).is_equal(raid.player.state.def.max_health)


## Owner, 2026-12-24 (it was the hull impact before): the raid music starts
## as the ship crashes into the level, on the insertion_crash frame.
func test_entry_flow_raid_music_starts_on_the_insertion_crash_frame() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	assert_str(_main.music.current).is_equal("entry")
	var at_impact: Array[String] = []
	var at_crash: Array[String] = []
	var record := func(id: StringName, _at: Vector2, _dir: Vector2) -> void:
		if id == &"hull_impact":
			at_impact.append(_main.music.current)
		elif id == &"insertion_crash":
			at_crash.append(_main.music.current)
	CueBus.cue.connect(record)
	await entry.finished
	await _ticks(30)
	CueBus.cue.disconnect(record)
	assert_array(at_impact).is_equal(["entry"])
	assert_array(at_crash).is_equal(["raid"])
	assert_float(_main.music._player.volume_db).is_equal(GameData.music().volumes["raid"])
	assert_str(_main.music.current).is_equal("raid")


## Owner, 2026-12-24: play starts at once after the hit. The raid is built
## under the launch, standing still, then only shown.
func test_entry_flow_raid_is_ready_under_the_launch_before_the_cut() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	entry.def.impact_seconds = 1.0
	await entry.struck
	var staged: RaidLevel = _main._staged_raid
	assert_int(_main.flow.state).is_equal(GameFlow.State.ENTRY)
	assert_bool(staged.is_node_ready()).is_true()
	assert_bool(staged.player.camera.enabled).is_false()
	await _ticks(5)
	assert_float(staged.intro.time).is_equal(0.0)
	await entry.finished
	await _ticks(2)
	assert_object(_main.raid()).is_same(staged)
	assert_bool(staged.player.camera.is_current()).is_true()
	assert_float(staged.intro.time).is_greater(0.0)


## Draft 104: building it all at the impact held the launch up for half a second.
func test_entry_flow_raid_is_built_before_the_hit_and_hidden_till_then() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	entry.def.flight_seconds = 3.0
	var staged: RaidLevel = _main._staged_raid
	for k: int in 120:
		if staged.is_built():
			break
		await get_tree().process_frame
	assert_bool(staged.is_built()).is_true()
	assert_int(entry.sequence.phase).is_less(EntrySequence.Phase.IMPACT)
	assert_bool(staged.visible).is_false()
	assert_bool(staged.hud().visible).is_false()
	entry.def.flight_seconds = 0.05
	await entry.struck
	assert_bool(staged.visible).is_true()
	assert_bool(staged.hud().visible).is_true()


## The raid waiting underneath has sounds of its own; only the launch's play.
func test_entry_flow_staged_raid_is_silent_until_it_is_shown() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	var pool: Node = _main._staged_raid.get_node("AudioPool")
	assert_bool(pool.get("muted")).is_true()
	await entry.finished
	await _ticks(2)
	assert_bool(pool.get("muted")).is_false()


## Draft 104: the raid's scene is made while the cannon opens; the launch uses that one.
func test_entry_flow_raid_made_at_the_cannon_is_the_one_launched() -> void:
	await _start()
	_main._on_cannon_opening()
	var made: RaidLevel = _main._staged_raid
	assert_bool(made.is_built()).is_false()
	assert_bool(made.visible).is_false()
	_main._on_cannon_opening()
	assert_object(_main._staged_raid).is_same(made)
	var entry: EntryLevel = await _launch()
	assert_object(_main._staged_raid).is_same(made)
	await entry.finished
	await _ticks(2)
	assert_object(_main.raid()).is_same(made)
	assert_object(made.run_kit).is_same(_main.run_kit)
	assert_bool(made.insertion).is_true()
