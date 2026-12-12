class_name EntryLevel
extends Node2D
## The entry (Stage 6, DESIGN §2-§3, Draft 34): between LAUNCH and the raid.
## The launch flash, fast flight, about 20 s of vertical bullet hell in a 3:4
## field (D1), then the insertion and the impact (D8). Power-ups collected
## are raid buffs (D3-D5). WASD moves; left mouse fires the spread, right
## mouse the laser (half speed, D9); defence pulses go off on their own.
## After a first finished entry, holding Space skips it with no buffs (D7).
## Esc pauses; quitting there goes straight to the raid with the buffs held.
## Dying here is not possible: the entry costs nothing carried (§3).
## Emits `finished` once, when the sequence is done.

signal finished(buffs: RunBuffs, completed: bool)

const PAUSE_MENU := preload("res://scenes/ui/pause_menu.tscn")
const SCREEN := Vector2(960, 540)
const SHAKE_PIXELS := 12.0
## Each cut of the sequence lands zoomed in and snaps back (owner, Draft 36:
## quick cuts, each with its own hit).
const PUNCH_ZOOM := 0.16
const PUNCH_SECONDS := 0.1

## The hulk the ship flies at (its threat and seed); null in tests (threat
## 0, seed 1).
var hulk: HulkDef
## A first entry was finished on this save, so it can be skipped (D7).
var skip_allowed: bool = false
var def: EntryDef
var run: EntryRun
var sequence: EntrySequence
var field_origin := Vector2.ZERO
## Seconds the skip key has been held.
var skip_held: float = 0.0
var skipped: bool = false
## Game CPU of the last rendered frame (its physics ticks plus the view
## sync), for the perf probe.
var frame_usec: int = 0

var _sent: bool = false
var _pause_menu: PauseMenu
var _backdrop: EntryBackdrop
var _view: EntryView
var _hud: EntryHud
var _overlay: EntryOverlay
var _menu_layer: CanvasLayer
var _shake_rng := RandomNumberGenerator.new()
var _sim_accum_usec: int = 0


func _ready() -> void:
	def = GameData.entry()
	var threat: int = hulk.base_threat if hulk != null else 0
	var seed_value: int = hulk.level_seed if hulk != null else 1
	var foes: Array[EntryFoeDef] = GameData.entry_foes()
	run = EntryRun.new(def, foes, GameData.entry_waves(), GameData.buffs(), threat, seed_value)
	sequence = EntrySequence.new(def)
	field_origin = Vector2(floorf((SCREEN.x - def.field_width) / 2.0), 0.0)
	_shake_rng.seed = seed_value
	_backdrop = _add(EntryBackdrop.new(), "Backdrop")
	_view = _add(EntryView.new(), "Field")
	_hud = _add(EntryHud.new(), "Panels")
	_overlay = _add(EntryOverlay.new(), "Overlay")
	_menu_layer = CanvasLayer.new()
	_menu_layer.name = "Menu"
	add_child(_menu_layer)


func hud() -> EntryHud:
	return _hud


func backdrop() -> EntryBackdrop:
	return _backdrop


func overlay() -> EntryOverlay:
	return _overlay


func view() -> EntryView:
	return _view


func pause_menu() -> PauseMenu:
	return _pause_menu


func _physics_process(delta: float) -> void:
	if sequence.is_done():
		_send()
		return
	var start: int = Time.get_ticks_usec()
	if sequence.phase == EntrySequence.Phase.SHMUP:
		_step_shmup(delta)
	if sequence.advance(delta, run.finished):
		_on_phase()
	_sim_accum_usec += Time.get_ticks_usec() - start


func _process(delta: float) -> void:
	var start: int = Time.get_ticks_usec()
	_backdrop.sync(delta)
	_view.sync(delta)
	_hud.sync(delta)
	_overlay.sync()
	var zoom: float = punch_zoom()
	scale = Vector2.ONE * (1.0 + zoom)
	position = _shake() - SCREEN / 2.0 * zoom
	frame_usec = _sim_accum_usec + Time.get_ticks_usec() - start
	_sim_accum_usec = 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not get_tree().paused and not sequence.is_done():
		open_pause_menu()
		get_viewport().set_input_as_handled()


## Esc: the pause menu; its second button goes straight to the raid (D9).
func open_pause_menu() -> PauseMenu:
	if _pause_menu == null:
		_pause_menu = PAUSE_MENU.instantiate()
		_pause_menu.entry = true
		_pause_menu.quit_confirmed.connect(quit_to_raid)
		_menu_layer.add_child(_pause_menu)
	_pause_menu.cue_at = SCREEN / 2.0
	_pause_menu.open()
	return _pause_menu


## Straight to the raid with the buffs held now.
func quit_to_raid() -> void:
	run.stop()
	sequence.finish()
	_send()


## Skips the rest of the shmup: no buffs, then the insertion (D7).
func skip() -> void:
	if run.finished:
		return
	skipped = true
	run.skip()
	CueBus.play(&"ui_select", SCREEN / 2.0)


func _step_shmup(delta: float) -> void:
	_tick_skip(delta)
	var move: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var spread: bool = Input.is_action_pressed("entry_spread")
	var laser: bool = Input.is_action_pressed("entry_laser")
	run.step(delta, move, spread, laser)
	_view.note_events(run)
	_hud.note_events(run)
	for k: int in run.events.size():
		CueBus.play(run.events[k], field_origin + run.event_at[k])


func _tick_skip(delta: float) -> void:
	if not skip_allowed or run.finished:
		return
	skip_held = skip_held + delta if Input.is_action_pressed("entry_skip") else 0.0
	if skip_held >= def.skip_hold_seconds:
		skip()


func _on_phase() -> void:
	var centre: Vector2 = SCREEN / 2.0
	match sequence.phase:
		EntrySequence.Phase.FLIGHT:
			CueBus.play(&"entry_flight", centre)
		EntrySequence.Phase.WARNING:
			CueBus.play(&"insertion_warning", centre)
		EntrySequence.Phase.IMPACT:
			CueBus.play(&"hull_impact", centre)
		EntrySequence.Phase.DONE:
			_send()


func _send() -> void:
	if _sent:
		return
	_sent = true
	finished.emit(run.buffs, run.completed)


## Extra zoom now: full on a cut, gone PUNCH_SECONDS later. None on the cut
## into the shmup (it would move what you are dodging).
func punch_zoom() -> float:
	if sequence.phase in [EntrySequence.Phase.SHMUP, EntrySequence.Phase.DONE]:
		return 0.0
	var left: float = 1.0 - clampf(sequence.time_in / PUNCH_SECONDS, 0.0, 1.0)
	return PUNCH_ZOOM * left * left


## The screen shake during the impact, fading out.
func _shake() -> Vector2:
	if sequence.phase != EntrySequence.Phase.IMPACT:
		return Vector2.ZERO
	var strength: float = SHAKE_PIXELS * (1.0 - sequence.progress())
	return Vector2(
		roundf(_shake_rng.randf_range(-strength, strength)),
		roundf(_shake_rng.randf_range(-strength, strength)),
	)


func _add(node: Node2D, node_name: String) -> Variant:
	node.name = node_name
	add_child(node)
	node.call("setup", self)
	return node
