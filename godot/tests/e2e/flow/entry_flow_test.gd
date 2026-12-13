extends GdUnitTestSuite
## The entry in the game flow (Stage 6, Draft 34): LAUNCH on the mothership
## (S2 as before), then the entry at the chosen hulk, then the raid opening
## on the insertion with the entry's buffs applied. A finished entry is
## counted and saved, which unlocks the skip (D7); GO IN NOW keeps the
## buffs (D9). Saves go to a scratch folder; the entry's timings are cut short.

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


## A slot 1 profile with a rifle, Main at the mothership, the entry on.
func _start(entries_finished: int = 0) -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.entries_finished = entries_finished
	Session.profile = profile
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.write_run_log = false
	_main.store = SaveStore.new(_root, GameData.catalog())
	_main.make_raid = _corridor
	_runner = scene_runner(_main)
	await _ticks(2)


## Launches; the entry comes up with short timings.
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
	def.flash_seconds = 0.05
	def.flight_seconds = 0.05
	def.shmup_seconds = 0.4
	def.warning_seconds = 0.05
	def.rush_seconds = 0.05
	def.impact_seconds = 0.05
	return entry


func test_entry_flow_launch_goes_to_the_entry() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	assert_int(_main.flow.state).is_equal(GameFlow.State.ENTRY)
	assert_object(entry).is_not_null()
	assert_bool(entry.skip_allowed).is_false()
	assert_bool(_main.store.load_profile(1).run_in_progress).is_true()


func test_entry_flow_finished_entry_opens_the_raid_on_the_insertion() -> void:
	await _start()
	await _launch()
	await _ticks(60)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	var raid: RaidLevel = _main.raid()
	assert_bool(raid.insertion).is_true()
	assert_object(raid.intro).is_not_null()
	await _ticks(130)
	assert_array(_cues).contains([&"insertion_crash", &"insertion_land"])


func test_entry_flow_insertion_holds_the_raid_then_lands_at_the_start() -> void:
	await _start()
	await _launch()
	await _ticks(40)
	var raid: RaidLevel = _main.raid()
	assert_bool(raid.intro.holding()).is_true()
	await _ticks(130)
	assert_bool(raid.intro.holding()).is_false()
	assert_vector(raid.player.position).is_equal(raid.layout.player_start)


func test_entry_flow_finished_entry_is_counted_and_saved() -> void:
	await _start()
	await _launch()
	await _ticks(60)
	assert_int(Session.profile.entries_finished).is_equal(1)
	assert_int(_main.store.load_profile(1).entries_finished).is_equal(1)


func test_entry_flow_skip_is_allowed_after_a_finished_entry() -> void:
	await _start(1)
	var entry: EntryLevel = await _launch()
	assert_bool(entry.skip_allowed).is_true()


func test_entry_flow_buffs_reach_the_raid() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	entry.def.shmup_seconds = 30.0
	for k: int in 20:
		if entry.sequence.phase == EntrySequence.Phase.SHMUP:
			break
		await _ticks(1)
	entry.run.buffs.add("max_health_up")
	entry.run.buffs.add("damage_up")
	entry.quit_to_raid()
	await _ticks(3)
	var raid: RaidLevel = _main.raid()
	assert_float(raid.player.state.max_health()).is_equal(115.0)
	assert_float(raid.projectiles.damage_scale).is_equal_approx(1.1, 0.0001)
	assert_str(raid.hud().buffs_text()).is_equal("BUFFS  HEALTH +15  DMG +10%")


func test_entry_flow_go_in_now_does_not_count_as_finished() -> void:
	await _start()
	var entry: EntryLevel = await _launch()
	entry.quit_to_raid()
	await _ticks(3)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_int(Session.profile.entries_finished).is_equal(0)


## Owner, 2026-12-13: the raid music starts the moment the ship smashes into
## the hull: on the same frame as the hull_impact cue, at full volume.
func test_entry_flow_raid_music_starts_on_the_hull_impact_frame() -> void:
	await _start()
	await _launch()
	assert_str(_main.music.current).is_equal("entry")
	var at_impact: Array[String] = []
	var record := func(id: StringName, _at: Vector2, _dir: Vector2) -> void:
		if id == &"hull_impact":
			at_impact.append(_main.music.current)
	CueBus.cue.connect(record)
	await _ticks(60)
	CueBus.cue.disconnect(record)
	assert_array(at_impact).is_equal(["raid"])
	assert_float(_main.music._player.volume_db).is_equal(GameData.music().volumes["raid"])
	assert_str(_main.music.current).is_equal("raid")
