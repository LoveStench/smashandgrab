extends GdUnitTestSuite
## Saves PNGs of the mothership (Drafts 32 and 70) to out/screenshots/: the
## deck and every room at 1080p and 1440p, plus their harder states,
## the cannon, the altar and SETTINGS at 1080p. Needs a real renderer.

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
	var states: Dictionary = {
		"deck": func(_s: MothershipScreen) -> void:
			pass,
	}
	for id: String in RoomList.IDS:
		if id != "altar":
			states[id] = _in_room.bind(id)
	return states


func _in_room(s: MothershipScreen, id: String) -> void:
	s.show_room(id)


func _to_bay(s: MothershipScreen) -> void:
	s.show_room("launch")


func test_mothership_room_screenshots_saved() -> void:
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
	var states: Dictionary = _kit_extras()
	states.merge(_room_extras())
	states.merge(_cannon_extras())
	var as_is: Callable = func(_s: MothershipScreen) -> void:
		pass
	states["deck_after_raid"] = [_tracking_profile(), as_is]
	states["deck_after_death"] = [_all_profile(), as_is]
	states["deck_new_game"] = [_new_profile(), as_is]
	states["deck_stash_full"] = [_full_profile(), as_is]
	states["settings"] = [
		_profile(0, false),
		func(s: MothershipScreen) -> void:
			s.add_child(preload("res://scenes/ui/settings_screen.tscn").instantiate()),
	]
	return states


func _kit_extras() -> Dictionary:
	return {
		"new_game": [_new_profile(), _to_bay],
		"stash_full": [_full_profile(), _to_bay],
		"chooser": [_profile(30, true), _pick_state.bind(LoadoutPlace.gun(1))],
		"gear_chooser": [_geared_profile(), _pick_state.bind(LoadoutPlace.gear(4))],
		"mods": [_modded_profile(), _pick_state.bind(LoadoutPlace.mod(1, 0))],
		"totals": [
			_modded_profile(),
			func(s: MothershipScreen) -> void:
				_to_bay(s)
				s.load_up().toggle_totals(),
		],
		"buffs": [
			_all_profile(),
			func(s: MothershipScreen) -> void:
				_to_bay(s)
				s.load_up().toggle_buffs(),
		],
		"freebie": [
			_all_profile(),
			func(s: MothershipScreen) -> void:
				_to_bay(s)
				s.load_up().kit.set_freebie(true),
		],
		"stash_picked": [_profile(30, true), _picked_state.bind(1)],
		"stash_many_picked": [_profile(58, true), _picked_state.bind(5)],
		"spares": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				s.show_room("shop")
				s.shop().show_side(ShopRoom.Tab.SELL)
				s.shop().ask_spares(),
		],
		"key_frame": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				_to_bay(s)
				for k: int in 3:
					s.focus().step(Vector2.RIGHT),
		],
	}


## Home for the first time: Gideon alone has come aboard.
func _first_home_profile() -> Profile:
	var profile: Profile = _first_run_profile()
	profile.extracted = 1
	profile.lessons_on = false
	return profile


## Lee is aboard, two bounties are under way, one is done, and the note is up.
func _noted_profile() -> Profile:
	var profile: Profile = _first_run_profile()
	profile.extracted = 3
	profile.crew_home = 3
	profile.crew.assign([DeckNews.STORY_GIVER, "the_good_doctor", "chief_engineer_lee"])
	for each: LessonDef in GameData.first_run().lessons:
		FirstRun.see(profile, each.id)
	profile.quests["recover_flight_recorder"] = QuestRules.ACTIVE
	profile.quests["doctor_fresh_samples"] = QuestRules.ACTIVE
	profile.quest_progress["doctor_fresh_samples"] = 6
	profile.quests["lee_spare_parts"] = QuestRules.ACTIVE
	profile.quest_progress["lee_spare_parts"] = 4
	return profile


## Gideon has said his piece.
func _welcomed_profile() -> Profile:
	var profile: Profile = _first_run_profile()
	for id: String in ["welcome", "rich", "job", "odds"]:
		FirstRun.see(profile, id)
	return profile


func _first_run_profile() -> Profile:
	var profile: Profile = _new_profile()
	FirstRun.begin(profile, true)
	return profile


func _room_extras() -> Dictionary:
	return {
		"quests_new_game": [_new_profile(), _in_room.bind("quests")],
		"quests_radiant": [_all_profile(), _in_room.bind("quests")],
		"quests_claims": [_claims_profile(), _in_room.bind("quests")],
		"quests_board": [
			_all_profile(),
			func(s: MothershipScreen) -> void:
				_in_room(s, "quests")
				s.quests().open_board(),
		],
		"quests_talk": [
			_all_profile(),
			func(s: MothershipScreen) -> void:
				_in_room(s, "quests")
				s.quests().talk_to("mabel_brasswell")
				s.quests().talk().finish_line(),
		],
		"quests_paid": [
			_first_home_profile(),
			func(s: MothershipScreen) -> void:
				_in_room(s, "quests")
				_pay(s, DeckNews.STORY_GIVER),
		],
		"quests_first_home": [_first_home_profile(), _in_room.bind("quests")],
		"deck_reminder": [
			_noted_profile(),
			func(s: MothershipScreen) -> void:
				s.guide().look(),
		],
		"quests_note": [
			_noted_profile(),
			func(s: MothershipScreen) -> void:
				_in_room(s, "quests")
				s.quests().open_board(),
		],
		"first_run_welcome": [
			_first_run_profile(),
			func(s: MothershipScreen) -> void:
				s.guide().look(),
		],
		"first_run_deck": [
			_welcomed_profile(),
			func(s: MothershipScreen) -> void:
				s.guide().look(),
		],
		"first_run_bay": [
			_first_run_profile(),
			func(s: MothershipScreen) -> void:
				_in_room(s, "launch")
				s.guide().look(),
		],
		"bench_shut": [_new_profile(), _in_room.bind("bench")],
		"bench_all": [_all_profile(), _in_room.bind("bench")],
		"bench_tracking": [_tracking_profile(), _in_room.bind("bench")],
		"bench_tune": [_bench_profile(), _in_bench.bind(BenchRoom.TUNE)],
		"bench_tune_offer": [
			_bench_profile(),
			func(s: MothershipScreen) -> void:
				_in_bench(s, BenchRoom.TUNE)
				s.bench().tune.act(),
		],
		"bench_inherit": [_bench_profile(), _to_inherit],
		"bench_inherit_ask": [
			_bench_profile(),
			func(s: MothershipScreen) -> void:
				_to_inherit(s)
				s.bench().tune.act(),
		],
		"bench_rack": [_bench_profile(), _in_bench.bind(BenchRoom.RACK)],
		"bench_rack_lost": [_bench_profile(true), _in_bench.bind(BenchRoom.RACK)],
		"bench_rack_empty_bay": [
			_bench_profile(),
			func(s: MothershipScreen) -> void:
				_in_bench(s, BenchRoom.RACK)
				s.bench().rack.take_out(),
		],
		"upgrades_new_game": [_new_profile(), _in_room.bind("upgrades")],
		"upgrades_point": [
			_new_profile(),
			func(s: MothershipScreen) -> void:
				_in_room(s, "upgrades")
				s.upgrade_room().open_for(GameData.first_run().upgrade),
		],
		"upgrades_all": [_all_profile(), _in_room.bind("upgrades")],
		"shop_ticket": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				s.show_room("shop")
				s.shop().lot_button("mabel_brasswell", 0).mouse_entered.emit(),
		],
		"launch_ticket": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				_to_bay(s)
				s.load_up().stash.grid().cell_hovered.emit(0),
		],
		"info": [
			_profile(30, true),
			func(s: MothershipScreen) -> void:
				s.show_room("upgrades")
				s.ask_how(),
		],
	}


## The words after a hand-in, with the reward under them.
func _pay(s: MothershipScreen, npc: String) -> void:
	var paid: QuestNotice = s.quests().notice_of(npc)
	s.quests().talk().say(GameData.npc(npc), PackedStringArray([paid.line_done]), "DONE")
	s.quests().talk().show_pay(paid, s.catalog)
	s.quests().talk().finish_line()


func _cannon_extras() -> Dictionary:
	return {
		"cannon": [_profile(30, true), _cannon_state.bind(1, 0.0)],
		"cannon_event": [_profile(30, true), _cannon_state.bind(0, 0.0)],
		"cannon_charging": [_profile(30, true), _cannon_state.bind(2, 0.6)],
		"cannon_space": [_profile(30, true), _cannon_state.bind(-1, 0.0)],
		"cannon_all_upgrades": [_all_profile(), _cannon_state.bind(1, 0.0)],
	}


func _pick_state(s: MothershipScreen, place: LoadoutPlace) -> void:
	_to_bay(s)
	s.load_up().kit.pick(place)


## `count` things picked in the stash.
func _picked_state(s: MothershipScreen, count: int) -> void:
	_to_bay(s)
	for k: int in count:
		s.load_up().stash.grid().slot_clicked.emit(s.profile.stash.slots[3 + k].uid, count > 1)


## Saving up for something with the most parts.
func _tracking_profile() -> Profile:
	var profile: Profile = _progress_profile()
	var most: ItemDef = GameData.catalog().item("shotgun")
	for item: ItemDef in GameData.catalog().items.values():
		if item.recipe.size() > most.recipe.size():
			most = item
	profile.unlocks[BenchRules.PREFIX + most.blueprint] = 1
	profile.tracked = [most.id, Session.progression().trees[0].nodes[-1].id]
	return profile


## No room at home, and a last hulk to go back to.
func _full_profile() -> Profile:
	var profile: Profile = _progress_profile()
	profile.last_hulk = 1
	profile.stash.capacity = GameData.pod().stash_capacity
	# Loose parts join stacks when the screen opens, so join them first.
	profile.stash.tidy(GameData.catalog())
	while profile.stash.free_slots() > 0:
		profile.stash.slots.append(PodSlot.make(profile.take_uid(), "smg", 1))
	return profile


## A new player's first look.
func _new_profile() -> Profile:
	return Profile.new_game(1, PackedStringArray(["recover_flight_recorder"]), 4242)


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
		"hunted": [_ritual_profile(10), _hunted_altar],
		"major": [_ritual_profile(1), _altar_state.bind(major)],
		"deepening": [_ritual_profile(4), _altar_state.bind(major)],
		"deepest": [_ritual_profile(9), _altar_state.bind(major)],
		"finished": [_ritual_profile(10), _altar_state.bind(major)],
		"launch_bay": [_ritual_profile(7), _to_bay],
		"umbra": [_profile(6, false), _in_room.bind("quests")],
	}
	for state: String in shots:
		var path: String = _out("altar_%s_1080p.png" % state)
		await _capture(SIZES["1080p"], _screen(shots[state][0], shots[state][1]), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 107: the first Major step by step, and the cannon on the hulk it called.
func test_first_major_screenshots_saved() -> void:
	var shots: Dictionary = {
		"tab": _guided_altar.bind(AltarState.Mode.MINOR, []),
		"lay": _guided_altar.bind(AltarState.Mode.MAJOR, []),
		"mean": _guided_altar.bind(AltarState.Mode.MAJOR, ["major_lay"]),
		"hold": _guided_altar.bind(AltarState.Mode.MAJOR, ["major_lay", "major_mean"]),
		"called": _called_cannon,
	}
	for state: String in shots:
		var path: String = _out("first_major_%s_1080p.png" % state)
		await _capture(SIZES["1080p"], _screen(_first_major_profile(), shots[state]), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func _first_major_profile() -> Profile:
	var profile: Profile = _profile(4, false)
	for quest: SideQuestDef in Session.progression().line_of(RitualDef.KEEPER).slice(0, 3):
		profile.quests[quest.id] = QuestRules.DONE
	ProfileDebug.add_item(profile, "glass_twins", 3, GameData.catalog())
	profile.lessons_on = true
	profile.lessons.append_array(["board", "everyone"])
	return profile


## The altar with `seen` behind you; the parts lie there once they were laid.
func _guided_altar(s: MothershipScreen, mode: AltarState.Mode, seen: Array) -> void:
	s.open_altar()
	s.altar().show_mode(mode)
	if mode == AltarState.Mode.MAJOR:
		FirstRun.see(s.profile, "major_tab")
	for id: String in seen:
		FirstRun.see(s.profile, id)
	if not seen.is_empty():
		s.altar().fill()
	await get_tree().process_frame
	s.guide().look()
	for mask: LessonMask in [s.guide().mask(), s.guide().hint_mask()]:
		if mask != null:
			mask.skip_fade()


func _called_cannon(s: MothershipScreen) -> void:
	s.open_altar()
	s.altar().show_mode(AltarState.Mode.MAJOR)
	s.altar().fill()
	s.altar().advance_hold(AltarScreen.HOLD_SECONDS)
	s.close_altar()
	_cannon_state(s, RitualMission.held(s.profile) + 1, 0.0)
	s.guide().look()
	for each: Node in s.cannon().get_children():
		if each is LessonMask:
			(each as LessonMask).skip_fade()


func _ritual_profile(level: int) -> Profile:
	var profile: Profile = _profile(4, false)
	for quest: SideQuestDef in Session.progression().line_of(RitualDef.KEEPER):
		profile.quests[quest.id] = QuestRules.DONE
	ProfileDebug.set_ritual_level(profile, level)
	ProfileDebug.add_kind(profile, "monster_part", 7, GameData.catalog())
	return profile


func _altar_state(s: MothershipScreen, mode: AltarState.Mode) -> void:
	s.open_altar()
	s.altar().show_mode(mode)
	s.altar().fill()


## Everything owned (the F9 profile).
func _hunted_altar(s: MothershipScreen) -> void:
	s.open_altar()
	s.altar().pick_lean(RitualRules.HUNTED)
	s.altar().fill()


func _all_profile() -> Profile:
	var profile: Profile = _profile(10, false)
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.all_upgrades:
			ProfileDebug.apply_preset(profile, preset, GameData.catalog(), Session.progression())
	return profile


## The BENCH debug profile; `lost` is just after a death in the whole set.
func _bench_profile(lost: bool = false) -> Profile:
	var profile: Profile = _profile(10, false)
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.id == "bench":
			ProfileDebug.apply_preset(profile, preset, GameData.catalog(), Session.progression())
	if lost:
		profile.gear = Profile.bare()
	return profile


func _in_bench(s: MothershipScreen, tab: String) -> void:
	s.show_room("bench")
	s.bench().open_tab(tab)


## A piece picked to be used up for the worn helmet's third line.
func _to_inherit(s: MothershipScreen) -> void:
	_in_bench(s, BenchRoom.TUNE)
	s.bench().tune.pick_line(2)
	for piece: PodSlot in s.profile.stash.slots:
		if piece.item_id == "gauntlets_epic":
			s.bench().tune.pick_piece(piece.uid)


## The cannon (Stage 7a) open with the reticle on hulk `index` (-1: empty
## space) and `charge` of the hold done.
func _cannon_state(s: MothershipScreen, index: int, charge: float) -> void:
	s.cannon_def.open_seconds = 0.0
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
	# One piece with an inherited line, the most words a piece can have.
	profile.gear[1].buffs.append("spread")
	profile.gear[1].grades.append(2)
	profile.stash.store(spare)
	return profile
