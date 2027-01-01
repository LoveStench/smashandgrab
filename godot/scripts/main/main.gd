class_name Main
extends Node
## Root scene. Runs the GameFlow (Stage 5 plan, step 2): shows the screen for
## each state in the game screen and moves the flow on when that screen is
## done. Raids play generated levels; F8 in a raid switches to the test level
## and back. Tests and probes still build the raid scene directly; flow tests
## swap `make_raid` for a small level.
## Launch and result (Stage 5 step 3): LAUNCH applies LaunchRules and saves
## (S2); the pod screen's LAUNCH, or leaving the death panel, applies
## ResultRules and saves (S3). Only a slotted profile is written.
## Title (Stage 5 step 4): the game opens on the three save slots; continuing
## or starting a slot puts its profile in the Session. Flow tests start at
## the mothership with a profile they made (`start_at_title` off).
## Mothership (Draft 69): the ship, its rooms and the LAUNCH BAY; each change
## it makes to the profile is saved (S1), Esc goes back to the title.
## Entry (Stage 6): after the launch write, the bullet-hell entry plays; its
## buffs ride in the run kit and the raid opens on the insertion.

@export var raid_scene: PackedScene
@export var generated_levels: bool = true
@export var write_run_log: bool = true
## Off in flow tests that start at the mothership with their own profile.
@export var start_at_title: bool = true
## LAUNCH plays the launch first (the ram into the hull, Draft 50); flow
## tests and probes that want the raid straight away turn it off.
@export var play_entry: bool = true

var flow := GameFlow.new()
var mothership_def: MothershipDef = GameData.mothership()
var catalog: ItemCatalog = Session.catalog()
var player_def: PlayerDef = GameData.player()
## Where slotted profiles are saved (tests point it at a scratch folder).
var store := SaveStore.new(SaveStore.DEFAULT_ROOT, Session.catalog())
## The kit of the run in progress (null between runs).
var run_kit: RunKit
## Builds the next raid (tests swap it). The raid is driven by Main.
var make_raid: Callable = _default_raid

## The launch is drawn over the raid that is being made ready under it.
const ENTRY_LAYER := 100
## The time a frame of the launch gives to building the raid, in microseconds.
const BUILD_USEC := 4000
## A frame of the launch this long (ms) is written to the log.
const SLOW_FRAME := 25.0

var _raid: RaidLevel
## The next raid: made as the cannon opens, built bit by bit during the launch,
## then waiting to be shown.
var _staged_raid: RaidLevel
var _entry: EntryLevel
## Whether the last run came in through the launch, for the run log:
## played or none.
var _entry_outcome: String = "none"
## The next raid opens on the insertion (it came from the entry).
var _insert_next: bool = false
var _pod_screen: PodScreen
var _mothership: MothershipScreen
var _title: TitleScreen
var _debug_panel: ProfileDebugPanel
var _licences: LicencesScreen
var _settings: SettingsScreen

@onready var _game_screen: GameScreen = $GameScreen


## Background music by flow state (data/music.json).
var music: MusicPlayer


func _ready() -> void:
	music = MusicPlayer.new()
	music.setup(GameData.music())
	add_child(music)
	flow.changed.connect(_show)
	if raid_scene != null:
		flow.start(start_at_title)


func _process(delta: float) -> void:
	if _entry != null:
		var beat: String = EntrySequence.Phase.keys()[_entry.sequence.phase]
		SlowLog.note_msec("launch frame, " + beat, delta * 1000.0, SLOW_FRAME)
	if _staged_raid == null:
		return
	if _entry == null:
		_staged_raid.warm_step()
	elif Session.is_prebuilt():
		_build_ahead()


func raid() -> RaidLevel:
	return _raid


func entry() -> EntryLevel:
	return _entry


func pod_screen() -> PodScreen:
	return _pod_screen


func mothership_screen() -> MothershipScreen:
	return _mothership


func debug_panel() -> ProfileDebugPanel:
	return _debug_panel


func title_screen() -> TitleScreen:
	return _title


func licences_screen() -> LicencesScreen:
	return _licences


func settings_screen() -> SettingsScreen:
	return _settings


func _show(state: GameFlow.State) -> void:
	_raid = null
	_entry = null
	_pod_screen = null
	_mothership = null
	_debug_panel = null
	_title = null
	_licences = null
	_settings = null
	music.play_for_state(GameFlow.State.keys()[state])
	match state:
		GameFlow.State.TITLE:
			_show_title()
		GameFlow.State.MOTHERSHIP:
			_show_mothership()
		GameFlow.State.ENTRY:
			_show_entry()
		GameFlow.State.RAID:
			_show_raid()
		GameFlow.State.POD:
			_show_pod_screen(flow.last_result)


func _show_title() -> void:
	_staged_raid = null # Freed with the screen before.
	_title = load("res://scenes/ui/title_screen.tscn").instantiate()
	_title.store = store
	_title.catalog = catalog
	_title.content = Session.level_content()
	_title.stash_capacity = GameData.pod().stash_capacity
	_title.cue_at = _screen_centre()
	_title.play.connect(_on_play)
	_title.quit_requested.connect(
		func() -> void:
			get_tree().quit(),
	)
	_title.licences_requested.connect(_show_licences)
	_title.settings_requested.connect(_show_settings)
	_game_screen.show_content(_menu_host(_title))


## Over the title (hidden meanwhile, so its keys rest); BACK shows it again.
func _show_licences() -> void:
	_licences = load("res://scenes/ui/licences_screen.tscn").instantiate()
	_licences.cue_at = _screen_centre()
	_title.get_parent().add_child(_licences)
	_licences.open(GameData.licences())
	_title.visible = false
	_licences.closed.connect(_close_licences)


func _close_licences() -> void:
	_licences.queue_free()
	_licences = null
	_title.visible = true


## Over the title in the same way.
func _show_settings() -> void:
	_settings = load("res://scenes/ui/settings_screen.tscn").instantiate()
	_settings.cue_at = _screen_centre()
	_title.get_parent().add_child(_settings)
	_title.visible = false
	_settings.closed.connect(_close_settings)


func _close_settings() -> void:
	_settings.queue_free()
	_settings = null
	_title.visible = true


## A slot continued or a new game made: its profile is the session's.
func _on_play(profile: Profile) -> void:
	var clock: float = _title.clock() if _title != null else 0.0
	Session.use_profile(profile)
	flow.enter_mothership()
	TitleFlight.begin(_mothership.get_parent(), clock)
	CueBus.play(&"ship_board", _screen_centre())


## The mothership screen (Draft 67): its places change the profile
## and each change is saved (S1); LAUNCH takes the chosen hulk and loadout.
func _show_mothership() -> void:
	_staged_raid = null # Freed with the screen before.
	_mothership = load("res://scenes/ui/mothership_screen.tscn").instantiate()
	_mothership.profile = Session.profile
	_mothership.catalog = catalog
	_mothership.content = Session.level_content()
	_mothership.mothership_def = mothership_def
	_mothership.player_def = player_def
	_mothership.pod_def = GameData.pod()
	_mothership.offer_def = Session.offer_def()
	_mothership.progression = Session.progression()
	_mothership.ritual_def = Session.rituals()
	_mothership.shop_def = Session.shops()
	_mothership.cannon_def = GameData.cannon()
	_mothership.offer_source = Session.offer
	_mothership.now_source = Session.now
	_mothership.cue_at = _screen_centre()
	Session.stash.capacity = _mothership.pod_def.stash_capacity
	_mothership.profile_changed.connect(_save)
	_mothership.launch_requested.connect(_on_launch_requested)
	_mothership.cannon_opening.connect(_on_cannon_opening)
	_mothership.back_requested.connect(
		func() -> void:
			flow.quit_to_title(),
	)
	var host: Node = _menu_host(_mothership)
	_debug_panel = ProfileDebugPanel.new()
	_debug_panel.setup(Session.profile, catalog, Session.level_content().quests)
	_debug_panel.profile_set.connect(_on_debug_profile)
	host.add_child(_debug_panel)
	_game_screen.show_content(host)


## F9 changed the profile: the mothership is shown again in the same place, with
## new hulks (quest rooms may have changed) and the panel still open.
func _on_debug_profile(changed: Profile, note: String) -> void:
	var room: String = _mothership.room
	changed.debug = true
	Session.use_profile(changed)
	_save()
	_show_mothership()
	_mothership.show_room(room)
	_debug_panel.open(note)


## The cannon fired at `hulk` (Stage 7a): a new part of it, then the launch
## write (S2); its level starts building while the entry plays.
func _on_launch_requested(loadout: Loadout, hulk: HulkDef) -> void:
	var from: int = Time.get_ticks_usec()
	Session.choose_hulk(hulk)
	Session.prebuild_level()
	if not launch(loadout):
		Session.drop_prebuild()
	SlowLog.note("the cut from the cannon", from)


## The scene of the next raid takes long to make, so it is made while the view
## is black. Backing out of the cannon keeps it for the next time.
func _on_cannon_opening() -> void:
	if play_entry and _staged_raid == null:
		_make_staged_raid()


## S2: the loadout leaves the profile and the run starts. False (and no
## change) if the cart costs more than the pool.
func launch(loadout: Loadout) -> bool:
	var upgrades: Upgrades = Session.upgrades()
	var kit: RunKit = LaunchRules.launch(
		Session.profile,
		loadout,
		upgrades.mothership(mothership_def),
	)
	if kit == null:
		return false
	run_kit = kit
	kit.upgrades = upgrades
	kit.sure_parts = Arrivals.needs_part(Session.profile, catalog)
	kit.start_buffs = loadout.start_buffs.to_run(GameData.buffs())
	kit.tracker = _new_tracker(kit)
	kit.tracker.on_launch(Session.profile)
	RitualMission.settle(Session.profile, Session.progression())
	if RitualRules.spend_hunt(Session.profile, Session.level_content(), Session.profile.last_hulk):
		Session.hulk_offer.clear()
	_save()
	_entry_outcome = "none"
	_insert_next = false
	return flow.launch(play_entry)


## Watches this run for the accepted quests. Made before the launch write, so
## what a death would lose is already gone from the save.
func _new_tracker(kit: RunKit) -> QuestTracker:
	var facts: RunFacts = RunFacts.of(
		Session.hulk,
		Session.level_content().difficulties,
		kit,
		catalog,
		kit.upgrades.pod(GameData.pod()).pod_capacity,
	)
	var accepted: Array[SideQuestDef] = []
	if Session.hulk == null or not Session.hulk.for_gear:
		accepted = SideQuestRules.accepted(Session.profile, Session.progression())
	return QuestTracker.new(Session.profile, accepted, facts)


## The launch (Draft 50): the drop ship rams the chosen hulk, then the raid.
func _show_entry() -> void:
	_entry = load("res://scenes/entry/entry_level.tscn").instantiate()
	_entry.hulk = Session.hulk
	_entry.struck.connect(_finish_raid)
	_entry.finished.connect(_on_entry_finished)
	var front := CanvasLayer.new()
	front.layer = ENTRY_LAYER
	var cover := ColorRect.new()
	cover.color = Color.BLACK
	cover.size = Vector2(GameScreen.SOURCE_SIZE)
	front.add_child(cover)
	front.add_child(_entry)
	_game_screen.show_content(_menu_host(front), _staged_raid)
	_stage_raid()


## Puts the raid under the launch, still to be built: all of it at once held
## the launch up for over half a second (Draft 104).
func _stage_raid() -> void:
	_insert_next = true
	if _staged_raid == null:
		_make_staged_raid()
	_send_out(_staged_raid)


func _make_staged_raid() -> void:
	var from: int = Time.get_ticks_usec()
	_staged_raid = make_raid.call()
	_staged_raid.stage()
	_game_screen.stage_content(_staged_raid)
	SlowLog.note("making the raid's scene", from)


## A few milliseconds of building each frame, once the level itself is done.
func _build_ahead() -> void:
	var from: int = Time.get_ticks_usec()
	while not _staged_raid.build_step():
		if Time.get_ticks_usec() - from >= BUILD_USEC:
			return


## The hull is hit: the raid is drawn for the first time under it, and whatever
## a slow PC has not built yet is built now.
func _finish_raid() -> void:
	_staged_raid.finish_build()


## The launch is over: the raid opens on the crash at the dock.
func _on_entry_finished() -> void:
	_entry_outcome = "played"
	_insert_next = true
	flow.entry_finished()


## `source`: -1 as built, 0 the test level, 1 generated (F8).
func _show_raid(source: int = -1) -> void:
	if _staged_raid != null:
		_raid = _staged_raid
		_staged_raid = null
		_game_screen.show_content(_raid)
		_raid.reveal()
	else:
		_raid = _new_raid(source)
		_game_screen.show_content(_raid)
	_insert_next = false
	if not _raid.insertion:
		# No crash to wait for (entry off, or a debug switch): start now.
		music.cut_to("raid")


## The next raid with this run's kit, not in the tree yet.
func _new_raid(source: int = -1) -> RaidLevel:
	var fresh: RaidLevel = make_raid.call()
	_send_out(fresh, source)
	return fresh


## Gives a raid that is not built yet this run's kit.
func _send_out(fresh: RaidLevel, source: int = -1) -> void:
	fresh.run_kit = run_kit
	fresh.mothership_def = mothership_def
	fresh.insertion = _insert_next and source < 0
	if source >= 0:
		fresh.generated = source == 1
	fresh.driven = true
	fresh.finished.connect(_on_raid_finished)
	fresh.switch_requested.connect(_on_switch_requested)


func _default_raid() -> RaidLevel:
	var fresh: RaidLevel = raid_scene.instantiate()
	fresh.generated = generated_levels
	fresh.write_run_log = write_run_log
	return fresh


func _on_raid_finished(result: RaidResult) -> void:
	if not result.extracted():
		ResultRules.died(Session.profile)
		if run_kit != null and run_kit.tracker != null:
			run_kit.tracker.finish(Session.profile, false)
		var row: Dictionary = _row(result.log_row, 0)
		run_kit = null
		_save()
		_log(row)
	flow.raid_finished(result)


## F8 in a raid: a fresh raid on the other level source.
func _on_switch_requested(use_generated: bool) -> void:
	generated_levels = use_generated
	_show_raid(1 if use_generated else 0)


## The pod screen sorts what came out into the stash and bit pool.
func _show_pod_screen(result: RaidResult) -> void:
	Session.stash.capacity = result.pod_def.stash_capacity
	_pod_screen = load("res://scenes/ui/pod_screen.tscn").instantiate()
	var pod: PodDef = Session.upgrades().pod(result.pod_def)
	_pod_screen.open(result.haul, catalog, pod, Session.stash, Session.bit_pool)
	GearRolls.fill(
		_pod_screen.sort.slots,
		catalog,
		hash("%d|%d" % [Session.profile.offer_seed, Session.profile.runs]),
		result.plain_gear,
	)
	_pod_screen.sort.freed = QuestRules.freed_items(Session.profile, Session.level_content().quests)
	_pod_screen.tracked = TrackList.of(Session.profile, catalog, Session.progression())
	_pod_screen.cue_at = _screen_centre()
	_pod_screen.homecoming_line = Homecoming.gun_line(run_kit, Session.profile, catalog)
	_pod_screen.refund_line = Homecoming.refund_line(run_kit, result.kit_left, mothership_def)
	_pod_screen.launched.connect(_on_pod_launched.bind(result))
	_game_screen.show_content(_menu_host(_pod_screen))
	PodLesson.add_to(_pod_screen, Session.profile)


## S3 for an extraction: the pod screen has stored the kept slots and bits;
## the gun and the refund come home in the same write.
func _on_pod_launched(kept_slots: int, recycled_bits: int, result: RaidResult) -> void:
	var refund: int = 0
	RitualRules.note_extraction(
		Session.profile,
		Session.rituals(),
		_pod_screen.sort.in_place(PodSort.POD),
		catalog,
	)
	BenchRules.learn_from(Session.profile, _pod_screen.sort.in_place(PodSort.POD), catalog)
	if run_kit != null and run_kit.tracker != null:
		run_kit.tracker.on_brought_home(_pod_screen.sort.in_place(PodSort.POD), catalog)
		run_kit.tracker.finish(Session.profile, true)
	if run_kit != null:
		refund = ResultRules.extracted(Session.profile, run_kit, result.kit_left, mothership_def)
	else:
		Session.profile.separate_uids()
	var row: Dictionary = _row(result.log_row, refund)
	run_kit = null
	_save()
	row["kept_slots"] = kept_slots
	row["recycled_bits"] = recycled_bits
	_log(row)
	flow.pod_launched()


## Writes a slotted profile (S2 and S3); a dev session (slot 0) is never saved.
func _save() -> void:
	if SaveStore.is_slot(Session.profile.slot) and not store.write(Session.profile):
		push_warning("Save failed: %s" % store.error)


## The run log row with the step 3 columns (kit, supplies, refund, slot).
func _row(base: Dictionary, refund: int) -> Dictionary:
	var row: Dictionary = base.duplicate()
	row["kit"] = "" if run_kit == null else ("freebie" if run_kit.freebie else "own")
	row["supplies_bits"] = 0 if run_kit == null else run_kit.paid
	row["refund_bits"] = refund
	row["slot"] = Session.profile.slot
	row["debug"] = Session.profile.debug
	row["entry"] = _entry_outcome
	row["gear"] = "" if run_kit == null else GearText.short_list(run_kit.gear, catalog)
	row["mods"] = "" if run_kit == null else ModText.short_list(run_kit.guns)
	var buffs: RunBuffs = null if run_kit == null else run_kit.buffs
	row["buffs"] = "" if buffs == null else " ".join(buffs.labels())
	if run_kit != null and run_kit.upgrades != null:
		row["upgrades"] = run_kit.upgrades.owned
		var power: float = run_kit.upgrades.power(
			player_def,
			GameData.kit().stim_heal,
			run_kit.stims,
		)
		row["power"] = "%.2f" % power
		if not run_kit.start_buffs.is_empty():
			row["buffs"] += " START " + " ".join(run_kit.start_buffs.labels())
	return row


func _log(row: Dictionary) -> void:
	if write_run_log and OS.is_debug_build() and not row.is_empty():
		RunLog.append(row)


## A screen outside the raid, with its own audio pool (the raid has one).
func _menu_host(screen: Node) -> Node:
	var host := Node.new()
	host.name = "Screen"
	host.add_child(load("res://scenes/audio/audio_pool.tscn").instantiate())
	host.add_child(screen)
	return host


## With no camera, sounds heard at full volume play at the screen centre.
static func _screen_centre() -> Vector2:
	return Vector2(GameScreen.SOURCE_SIZE) / 2.0
