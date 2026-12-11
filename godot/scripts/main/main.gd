class_name Main
extends Node
## Root scene. Runs the GameFlow (Stage 5 plan, step 2): shows the screen for
## each state in the game screen and moves the flow on when that screen is
## done. Until the title and mothership screens exist (steps 4 and 5) the
## flow starts at the mothership, and the mothership is the hulk picker (it
## moves to the launch tab later). Raids play generated levels; F8 in a raid
## switches to the test level and back. Tests and probes still build the
## raid scene directly; flow tests swap `make_raid` for a small level.

@export var raid_scene: PackedScene
@export var generated_levels: bool = true
@export var write_run_log: bool = true

var flow := GameFlow.new()
## Builds the next raid (tests swap it). The raid is driven by Main.
var make_raid: Callable = _default_raid

var _raid: RaidLevel
var _pod_screen: PodScreen
var _picker: HulkPicker

@onready var _game_screen: GameScreen = $GameScreen


func _ready() -> void:
	flow.changed.connect(_show)
	if raid_scene != null:
		flow.start(false)


func raid() -> RaidLevel:
	return _raid


func pod_screen() -> PodScreen:
	return _pod_screen


func hulk_picker() -> HulkPicker:
	return _picker


func _show(state: GameFlow.State) -> void:
	_raid = null
	_pod_screen = null
	_picker = null
	match state:
		GameFlow.State.MOTHERSHIP:
			_show_mothership()
		GameFlow.State.RAID:
			_show_raid()
		GameFlow.State.POD:
			_show_pod_screen(flow.last_result)


## The mothership stand-in: the hulk picker (the launch tab hosts it in
## step 5). Choosing a hulk launches.
func _show_mothership() -> void:
	_picker = HulkPicker.new()
	_picker.name = "HulkPicker"
	_picker.cue_at = _screen_centre()
	_picker.open(Session.offer(), Session.level_content())
	_picker.chosen.connect(_on_hulk_chosen)
	_game_screen.show_content(_menu_host(_picker))


func _on_hulk_chosen(index: int) -> void:
	Session.choose(index)
	flow.launch()


## `source`: -1 as built, 0 the test level, 1 generated (F8).
func _show_raid(source: int = -1) -> void:
	_raid = make_raid.call()
	if source >= 0:
		_raid.generated = source == 1
	_raid.driven = true
	_raid.finished.connect(_on_raid_finished)
	_raid.switch_requested.connect(_on_switch_requested)
	_game_screen.show_content(_raid)


func _default_raid() -> RaidLevel:
	var fresh: RaidLevel = raid_scene.instantiate()
	fresh.generated = generated_levels
	fresh.write_run_log = write_run_log
	return fresh


func _on_raid_finished(result: RaidResult) -> void:
	if not result.extracted():
		_log(result.log_row)
	flow.raid_finished(result)


## F8 in a raid: a fresh raid on the other level source.
func _on_switch_requested(use_generated: bool) -> void:
	generated_levels = use_generated
	_show_raid(1 if use_generated else 0)


## The pod screen sorts what came out into the stash and bit pool.
func _show_pod_screen(result: RaidResult) -> void:
	Session.stash.capacity = result.pod_def.stash_capacity
	_pod_screen = load("res://scenes/ui/pod_screen.tscn").instantiate()
	_pod_screen.open(
		result.haul,
		GameData.catalog(),
		result.pod_def,
		Session.stash,
		Session.bit_pool,
	)
	_pod_screen.cue_at = _screen_centre()
	_pod_screen.launched.connect(_on_pod_launched.bind(result))
	_game_screen.show_content(_menu_host(_pod_screen))


func _on_pod_launched(kept_slots: int, recycled_bits: int, result: RaidResult) -> void:
	var row: Dictionary = result.log_row.duplicate()
	row["kept_slots"] = kept_slots
	row["recycled_bits"] = recycled_bits
	_log(row)
	flow.pod_launched()


func _log(row: Dictionary) -> void:
	if write_run_log and OS.is_debug_build() and not row.is_empty():
		RunLog.append(row)


## A screen outside the raid, with its own audio pool (the raid has one).
func _menu_host(screen: Control) -> Node:
	var host := Node.new()
	host.name = "Screen"
	host.add_child(load("res://scenes/audio/audio_pool.tscn").instantiate())
	host.add_child(screen)
	return host


## With no camera, sounds heard at full volume play at the screen centre.
static func _screen_centre() -> Vector2:
	return Vector2(GameScreen.SOURCE_SIZE) / 2.0
