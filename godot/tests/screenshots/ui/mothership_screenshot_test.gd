extends GdUnitTestSuite
## Saves PNGs of the mothership (Stage 5 steps 5-6) to out/screenshots/: each
## tab at 1080p and 1440p (LOADOUT with bought supplies, STASH, COMMS with the
## recorder ready, LAUNCH), plus the gun chooser, the freebie kit,
## the shops, a full stash over capacity, and COMMS after the hand-in
## with a claim waiting, at 1080p. Needs a real renderer.

const MAIN := preload("res://scenes/main/main.tscn")
const SCREEN := preload("res://scenes/ui/mothership_screen.tscn")
const SIZES := { "1080p": Vector2i(1920, 1080), "1440p": Vector2i(2560, 1440) }
const PARTS: Array[String] = [
	"scrap_plating",
	"servo_motor",
	"reagent_vial",
	"gyro_core",
	"tissue_sample",
	"gold_filament",
	"glandular_sac",
	"catalyst_ampoule",
]


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()
	Session.reset()


## A slot 1 profile: a rifle equipped, 1,240 bits, `parts` stash slots of
## mixed parts plus a shotgun, an SMG and (if `recorder`) the flight recorder.
## The quest is accepted (the offer screenshot puts it back to available).
func _profile(parts: int, recorder: bool) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray(["recover_flight_recorder"]), 4242)
	profile.quests["recover_flight_recorder"] = QuestRules.ACTIVE
	profile.bit_pool.bits = 1240
	profile.runs = 12
	profile.extracted = 9
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.guns[1] = PodSlot.make(profile.take_uid(), "revolver", 1)
	var kept: Array[PodSlot] = [
		PodSlot.make(profile.take_uid(), "shotgun", 1),
		PodSlot.make(profile.take_uid(), "smg", 1),
	]
	if recorder:
		kept.append(PodSlot.make(profile.take_uid(), "flight_recorder", 1))
	for k: int in parts:
		kept.append(PodSlot.make(profile.take_uid(), PARTS[k % PARTS.size()], 1 + k % 7))
	profile.stash.store(kept)
	return profile


## The screen over its own audio pool; `prepare` runs once it is ready.
func _screen(profile: Profile, prepare: Callable) -> Control:
	Session.reset()
	Session.offer_seed = 4242
	Session.clock_override = 1_000_000
	Session.use_profile(profile)
	var screen: MothershipScreen = SCREEN.instantiate()
	screen.profile = profile
	screen.catalog = GameData.catalog()
	screen.content = Session.level_content()
	screen.mothership_def = GameData.mothership()
	screen.player_def = GameData.player()
	screen.pod_def = GameData.pod()
	screen.offer_def = Session.offer_def()
	screen.progression = Session.progression()
	screen.ritual_def = Session.rituals()
	screen.shop_def = Session.shops()
	screen.cannon_def = GameData.cannon()
	screen.offer_source = Session.offer
	screen.now_source = Session.now
	screen.capture_cannon_mouse = false
	screen.ready.connect(
		func() -> void:
			prepare.call(screen),
	)
	return screen


func _states() -> Dictionary:
	return {
		"loadout": func(s: MothershipScreen) -> void:
			s.loadout_tab().buy(Quartermaster.Supply.STIM)
			s.loadout_tab().buy(Quartermaster.Supply.GRENADE),
		"stash": func(s: MothershipScreen) -> void:
			s.show_tab(MothershipScreen.Tab.STASH, false),
		"comms": func(s: MothershipScreen) -> void:
			s.show_tab(MothershipScreen.Tab.COMMS, false),
		"launch": func(s: MothershipScreen) -> void:
			s.show_tab(MothershipScreen.Tab.LAUNCH, false),
	}


func test_mothership_tab_screenshots_saved() -> void:
	var states: Dictionary = _states()
	for label: String in SIZES:
		for state: String in states:
			var path: String = _out("mothership_%s_%s.png" % [state, label])
			await _capture(SIZES[label], _screen(_profile(30, true), states[state]), path)
			assert_bool(FileAccess.file_exists(path)).is_true()


func test_mothership_extra_screenshots_saved() -> void:
	var extras: Dictionary = _extras()
	for state: String in extras:
		var path: String = _out("mothership_%s_1080p.png" % state)
		var pair: Array = extras[state]
		await _capture(SIZES["1080p"], _screen(pair[0], pair[1]), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


## Extra 1080p states: name -> [profile, prepare].
func _extras() -> Dictionary:
	return {
		"chooser": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				s.loadout_tab().pick(LoadoutPlace.gun(1)),
		],
		"gear": [
			_geared_profile(),
			func(s: MothershipScreen) -> void:
				s.loadout_tab().describe(LoadoutPlace.gear(4)),
		],
		"gear_chooser": [
			_geared_profile(),
			func(s: MothershipScreen) -> void:
				s.loadout_tab().pick(LoadoutPlace.gear(4)),
		],
		"mods": [
			_modded_profile(),
			func(s: MothershipScreen) -> void:
				s.loadout_tab().pick(LoadoutPlace.mod(1, 0)),
		],
		"bench_mods": [
			_modded_profile(),
			func(s: MothershipScreen) -> void:
				_comms_state(s, "mabel_brasswell", CommsTab.Sub.BENCH)
				(s.find_children("*", "CommsTab", true, false)[0] as CommsTab).bench.set_filter(
					"MODS"
				),
		],
		"bench_gear": [
			_all_profile(),
			func(s: MothershipScreen) -> void:
				_comms_state(s, "mabel_brasswell", CommsTab.Sub.BENCH)
				(s.find_children("*", "CommsTab", true, false)[0] as CommsTab).bench.set_filter(
					"GEAR"
				),
		],
		"freebie": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				s.loadout_tab().set_freebie(true),
		],
		"shop_buy": [_profile(30, true), _comms_state.bind("chief_engineer_lee", CommsTab.Sub.SHOP)],
		"shop_sell": [_profile(30, true), _sell_state],
		"shop_closed": [_profile(30, true), _comms_state.bind("mother_umbra", CommsTab.Sub.SHOP)],
		"stash_full": [
			_profile(58, true),
			func(s: MothershipScreen) -> void:
				s.show_tab(MothershipScreen.Tab.STASH, false),
		],
		"claims": [
			_claims_profile(),
			func(s: MothershipScreen) -> void:
				s.show_tab(MothershipScreen.Tab.COMMS, false),
		],
		"comms_available": [
			_available_profile(),
			func(s: MothershipScreen) -> void:
				s.show_tab(MothershipScreen.Tab.COMMS, false),
		],
		"comms_lee_upgrades": [
			_progress_profile(),
			_comms_state.bind("chief_engineer_lee", CommsTab.Sub.UPGRADES),
		],
		"comms_doctor_quests": [
			_progress_profile(),
			_comms_state.bind("the_good_doctor", CommsTab.Sub.QUESTS),
		],
		"comms_doctor_talk": [
			_progress_profile(),
			_comms_state.bind("the_good_doctor", CommsTab.Sub.TALK),
		],
		"comms_mabel_bench": [
			_progress_profile(),
			_comms_state.bind("mabel_brasswell", CommsTab.Sub.BENCH),
		],
		"comms_mabel_radiant": [
			_all_profile(),
			_comms_state.bind("mabel_brasswell", CommsTab.Sub.QUESTS),
		],
		"cannon_all_upgrades": [_all_profile(), _rack_state],
		"freebie_second_gun": [
			_all_profile(),
			func(s: MothershipScreen) -> void:
				s.loadout_tab().set_freebie(true),
		],
		"cannon": [_profile(30, true), _cannon_state.bind(1, 0.0)],
		"cannon_event": [_profile(30, true), _cannon_state.bind(0, 0.0)],
		"cannon_charging": [_profile(30, true), _cannon_state.bind(2, 0.6)],
		"cannon_space": [_profile(30, true), _cannon_state.bind(-1, 0.0)],
		"stash_hover": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				s.show_tab(MothershipScreen.Tab.STASH, false)
				s.stash_tab()._on_hovered(1),
		],
	}


## Draft 58: a modded rifle and a pair of SMGs, every slot open.
func _modded_profile() -> Profile:
	var profile: Profile = _geared_profile()
	for id: String in ["scorcher", "long_barrel", "splitter"]:
		var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), id, 1)]
		profile.stash.store(kept)
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.guns[0].set_mod(0, "wide_bore")
	profile.guns[1] = PodSlot.make(profile.take_uid(), "smg", 1)
	profile.guns[1].off_hand = PodSlot.make(profile.take_uid(), "smg", 1)
	for node: String in ["gun_bench", "gun_mod_feed", "gun_mod_utility", "gun_dual_wield"]:
		profile.unlocks[node] = 1
	for id: String in ["splitter", "slug_press"]:
		profile.unlocks["learned:%s_blueprint" % id] = 1
	return profile


## Stage 8: two side quests done, one half way, some upgrades and a blueprint
## to learn beside one learned.
func _progress_profile() -> Profile:
	var profile: Profile = _profile(24, false)
	var progression: ProgressionContent = Session.progression()
	for npc: String in progression.npcs():
		if progression.tree_of(npc) == null:
			continue
		var line: Array[SideQuestDef] = progression.line_of(npc)
		profile.quests[line[0].id] = QuestRules.DONE
		profile.quests[line[1].id] = QuestRules.ACTIVE
		profile.quest_progress[line[1].id] = line[1].objective.count / 2
		for k: int in 2:
			var nodes: Array[UpgradeNode] = progression.tree_of(npc).nodes
			profile.unlocks[nodes[k].id] = 1
	profile.unlocks[BenchRules.PREFIX + "shotgun_blueprint"] = 1
	ProfileDebug.add_item(profile, "rpg_blueprint", 1, GameData.catalog())
	return profile


## Draft 59: the altar and Mother Umbra. `level` is the ritual level.
func test_altar_screenshots_saved() -> void:
	var minor := AltarState.Mode.MINOR
	var major := AltarState.Mode.MAJOR
	var shots: Dictionary = {
		"minor": [_ritual_profile(2), _altar_state.bind(minor)],
		"major": [_ritual_profile(1), _altar_state.bind(major)],
		"deepening": [_ritual_profile(4), _altar_state.bind(major)],
		"deepest": [_ritual_profile(9), _altar_state.bind(major)],
		"finished": [_ritual_profile(10), _altar_state.bind(major)],
		"launch": [
			_ritual_profile(7),
			func(s: MothershipScreen) -> void:
				s.show_tab(MothershipScreen.Tab.LAUNCH, false),
		],
		"umbra": [
			_profile(6, false),
			func(s: MothershipScreen) -> void:
				_comms_state(s, RitualDef.KEEPER, CommsTab.Sub.QUESTS),
		],
		"stash": [
			_ritual_profile(2),
			func(s: MothershipScreen) -> void:
				s.show_tab(MothershipScreen.Tab.STASH, false),
		],
	}
	for state: String in shots:
		var path: String = _out("altar_%s_1080p.png" % state)
		await _capture(SIZES["1080p"], _screen(shots[state][0], shots[state][1]), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func _ritual_profile(level: int) -> Profile:
	var profile: Profile = _profile(4, false)
	for quest: SideQuestDef in Session.progression().line_of(RitualDef.KEEPER):
		profile.quests[quest.id] = QuestRules.DONE
	ProfileDebug.set_ritual_level(profile, level)
	ProfileDebug.add_kind(profile, "monster_part", 7, GameData.catalog())
	return profile


func _altar_state(s: MothershipScreen, mode: AltarState.Mode) -> void:
	s.show_tab(MothershipScreen.Tab.LAUNCH, false)
	s.open_altar()
	s.altar().show_mode(mode)
	s.altar().fill()


## Everything owned (the F9 profile).
func _all_profile() -> Profile:
	var profile: Profile = _profile(10, false)
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.all_upgrades:
			ProfileDebug.apply_preset(profile, preset, GameData.catalog(), Session.progression())
	return profile


func _comms_state(s: MothershipScreen, npc: String, sub: CommsTab.Sub) -> void:
	s.show_tab(MothershipScreen.Tab.COMMS, false)
	s.comms_tab().show_npc(npc, false)
	s.comms_tab().show_sub(sub, false)


func _rack_state(s: MothershipScreen) -> void:
	_cannon_state(s, 1, 0.0)
	for k: int in [0, 3]:
		s.cannon().rack().press(k)


## The cannon (Stage 7a) open with the reticle on hulk `index` (-1: empty
## space) and `charge` of the hold done.
func _cannon_state(s: MothershipScreen, index: int, charge: float) -> void:
	s.cannon_def.open_seconds = 0.0
	s.show_tab(MothershipScreen.Tab.LAUNCH, false)
	s._open_cannon()
	var cannon: CannonScreen = s.cannon()
	cannon.set_process(false)
	cannon.set_process_input(false)
	cannon.aim.aim = cannon.aim.positions[index] if index >= 0 else Vector2(0, 170)
	if charge > 0.0:
		cannon.aim.press()
		cannon.aim.charge = charge * s.cannon_def.hold_seconds
		cannon.aim.aim = cannon.aim.positions[index]
	cannon._update_hover()
	cannon.queue_redraw()


## Three things picked to sell to Mabel, one hovered.
func _sell_state(s: MothershipScreen) -> void:
	_comms_state(s, "mabel_brasswell", CommsTab.Sub.SHOP)
	var shop: ShopPanel = (s.find_children("*", "CommsTab", true, false)[0] as CommsTab).shop
	shop.show_side(true)
	for k: int in 3:
		shop.grid().slot_clicked.emit(s.profile.stash.slots[3 + k].uid, false)
	shop.grid().cell_hovered.emit(3)


## A new game's quest, available and not yet accepted (ACCEPT on the card).
func _available_profile() -> Profile:
	var profile: Profile = _profile(10, false)
	profile.quests["recover_flight_recorder"] = QuestRules.AVAILABLE
	return profile


## The quest done, the stash full and the rifle waiting in the claim queue.
func _claims_profile() -> Profile:
	var profile: Profile = _profile(58, false)
	profile.quests["recover_flight_recorder"] = "done"
	profile.claims.append(PodSlot.make(profile.take_uid(), "rifle", 1))
	return profile


func test_mothership_debug_panel_screenshot_saved() -> void:
	var path: String = _out("mothership_debug_1080p.png")
	var profile: Profile = _profile(30, true)
	var screen: Control = _screen(
		profile,
		func(shown: MothershipScreen) -> void:
			var panel := ProfileDebugPanel.new()
			panel.setup(profile, GameData.catalog(), Session.level_content().quests)
			shown.add_child(panel)
			panel.open("Profile set to RICH"),
	)
	await _capture(SIZES["1080p"], screen, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func _out(file: String) -> String:
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../out/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join(file)


func _capture(window_size: Vector2i, content: Node, path: String) -> void:
	var host: SubViewport = auto_free(SubViewport.new())
	host.size = window_size
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(host)
	var game: Node = MAIN.instantiate()
	game.raid_scene = null
	host.add_child(game)
	game.get_node("GameScreen").show_content(content)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png(path)
	host.queue_free()


## Four pieces and an implant worn, more implants in the stash.
func _geared_profile() -> Profile:
	var profile: Profile = _profile(4, false)
	var ids: Array[String] = ["helmet_epic", "armour_rare", "gauntlets_uncommon", "boots_common"]
	ids.append("adrenal_epic")
	for k: int in ids.size():
		profile.gear[k] = PodSlot.make(profile.take_uid(), ids[k], 1)
	var spare: Array[PodSlot] = []
	for id: String in [
		"heart_epic",
		"lure_rare",
		"nerve_uncommon",
		"stim_gland_common",
		"clot_rare",
	]:
		spare.append(PodSlot.make(profile.take_uid(), id, 1))
	GearRolls.fill(profile.gear, GameData.catalog(), 5)
	GearRolls.fill(spare, GameData.catalog(), 5)
	profile.stash.store(spare)
	return profile
