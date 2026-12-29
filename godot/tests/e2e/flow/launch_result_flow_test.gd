extends GdUnitTestSuite
## The launch and result writes through Main (Stage 5 step 3, Draft 30): S2
## takes the gun out and sets the run flag on disk; extraction brings it home
## with the refund at the pod screen's LAUNCH (S3); death loses it; the
## freebie SMG becomes yours; a close mid-run reloads as a loss. Saves go to
## a scratch folder.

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


func before_test() -> void:
	Session.reset()
	_root = SaveScratch.make()


func after_test() -> void:
	get_tree().paused = false
	Session.reset()
	SaveScratch.remove(_root)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


func _corridor(invulnerable: bool) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.rows_override = PackedStringArray(CORRIDOR)
	level.place_sleepers = false
	level.invulnerable = invulnerable
	level.write_run_log = false
	return level


## A profile in `slot` (0 is a dev session), with a rifle in the loadout slot if
## `armed`. The slot is set first: opening the mothership stocks the shops and saves.
func _start(armed: bool, invulnerable: bool = true, slot: int = 1) -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	profile.slot = slot
	if armed:
		profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.bit_pool.bits = 200
	Session.profile = profile
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	# Straight into the raid: the entry has its own flow tests (Stage 6).
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = SaveStore.new(_root, GameData.catalog())
	_main.make_raid = _corridor.bind(invulnerable)
	_runner = scene_runner(_main)
	await _ticks(2)


## Launches with the default loadout plus `stims` bought.
func _launch(stims: int = 0) -> void:
	var loadout: Loadout = Loadout.default_for(
		Session.profile,
		_main.mothership_def,
		_main.player_def,
	)
	for k: int in stims:
		loadout.cart.buy(Quartermaster.Supply.STIM)
	assert_bool(_main.launch(loadout)).is_true()
	await _ticks(2)


## Extracts and opens the pod screen (not launched yet).
func _extract() -> PodScreen:
	var raid: RaidLevel = _main.raid()
	TestRaids.leave(raid)
	await _ticks(70)
	await _press("interact")
	return _main.pod_screen()


func _launch_pod(screen: PodScreen) -> void:
	screen.try_launch()
	await _ticks(2)


func _on_disk() -> Profile:
	return _main.store.load_profile(1)


func test_launch_removes_loadout_in_same_write() -> void:
	await _start(true)
	await _launch(1)
	var disk: Profile = _on_disk()
	assert_bool(disk.run_in_progress).is_true()
	assert_object(disk.guns[0]).is_null()
	assert_int(disk.bit_pool.bits).is_equal(160)
	assert_int(disk.runs).is_equal(1)
	assert_str(_main.raid().player.armament.current().id).is_equal("rifle")
	# One bought and one free (Draft 85).
	assert_int(_main.raid().consumables.stims).is_equal(2)


func test_flow_full_loop_extract_brings_the_gun_home_with_the_refund() -> void:
	await _start(true)
	await _launch(1)
	var screen: PodScreen = await _extract()
	assert_str(screen.homecoming_text()).is_equal("RIFLE returns to your loadout")
	assert_str(screen.refund_text()).contains("+40 bits refund")
	await _launch_pod(screen)
	var disk: Profile = _on_disk()
	assert_str(disk.guns[0].item_id).is_equal("rifle")
	assert_bool(disk.run_in_progress).is_false()
	assert_int(disk.bit_pool.bits).is_equal(200)
	assert_int(disk.extracted).is_equal(1)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_flow_full_loop_death_loses_the_gun() -> void:
	await _start(true, false)
	await _launch(1)
	_main.raid().player.take_hit(99999.0)
	await _ticks(3)
	assert_str(_main.raid().hud().run_end_text()).contains("LOST  RIFLE (your gun)")
	await _press("interact")
	var disk: Profile = _on_disk()
	assert_object(disk.guns[0]).is_null()
	assert_int(disk.bit_pool.bits).is_equal(160)
	assert_int(disk.died).is_equal(1)
	assert_bool(disk.run_in_progress).is_false()


func test_flow_full_loop_freebie_extract_makes_the_smg_yours() -> void:
	await _start(false)
	await _launch()
	assert_str(_main.raid().player.armament.current().id).is_equal("smg")
	var screen: PodScreen = await _extract()
	assert_str(screen.homecoming_text()).is_equal("SMG becomes yours (loadout)")
	assert_str(screen.refund_text()).is_empty()
	await _launch_pod(screen)
	assert_str(_on_disk().guns[0].item_id).is_equal("smg")


func test_flow_full_loop_close_mid_run_reloads_as_a_loss() -> void:
	await _start(true)
	await _launch()
	# The game closes here: only the file is left.
	var disk: Profile = _on_disk()
	assert_bool(disk.settle_lost_run()).is_true()
	assert_object(disk.guns[0]).is_null()
	assert_int(disk.lost_at_close).is_equal(1)


func test_flow_dev_session_writes_nothing() -> void:
	await _start(true, true, 0)
	await _launch()
	assert_int(_main.store.state(1)).is_equal(SaveStore.State.EMPTY)
	assert_object(Session.profile.guns[0]).is_null()


func test_flow_pause_quit_counts_loss() -> void:
	await _start(true)
	await _launch(1)
	_main.raid().open_pause_menu().quit()
	await _ticks(3)
	assert_str(_main.raid().hud().run_end_text()).starts_with("ABANDONED")
	await _press("interact")
	var disk: Profile = _on_disk()
	assert_object(disk.guns[0]).is_null()
	assert_int(disk.bit_pool.bits).is_equal(160)
	assert_int(disk.died).is_equal(1)
	assert_bool(disk.run_in_progress).is_false()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


## Bug (playtest 2026-12-11): through the real GameScreen, Esc opened the
## pause menu but nothing closed it: the paused SubViewportContainer stopped
## passing input to the game viewport.
func test_flow_pause_esc_resumes_through_game_screen() -> void:
	await _start(true)
	await _launch()
	await _press("pause")
	assert_bool(_main.raid().pause_menu().is_open()).is_true()
	await _press("pause")
	assert_bool(_main.raid().pause_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_flow_pause_enter_picks_through_game_screen() -> void:
	await _start(true)
	await _launch()
	await _press("pause")
	await _press("ui_accept")
	assert_bool(_main.raid().pause_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_flow_pause_freezes_the_raid_through_game_screen() -> void:
	await _start(true)
	await _launch()
	await _press("pause")
	var oxygen: float = _main.raid().run.oxygen.seconds_left
	await _ticks(30)
	assert_float(_main.raid().run.oxygen.seconds_left).is_equal(oxygen)
