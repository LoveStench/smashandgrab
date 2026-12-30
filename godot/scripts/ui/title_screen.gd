class_name TitleScreen
extends Control
## The title screen (Stage 5 step 4, Drafts 31 and 96): the altar room with a hulk
## in the ritual's ring (TitleBackdrop) and three save slots in a column. Empty:
## NEW GAME. Saved: CONTINUE, or DELETE behind a confirm naming what goes. A
## damaged slot: NEW GAME HERE or DELETE, each behind a confirm. A slot from
## a newer build: no buttons. Continuing a slot whose run was lost at close
## shows "Last run lost" first. SETTINGS, LICENCES and QUIT below. Keys: 1-3
## pick a slot, Up/Down go through every button, Left/Right along the bottom
## row, Enter presses, Del deletes, Esc backs out of a dialog. Look:
## docs/ui-style.md.

signal play(profile: Profile)
signal settings_requested
signal licences_requested
signal quit_requested

enum Dialog {
	NONE,
	DELETE,
	NEW_HERE,
	LOST,
	FIRST_RUN,
}

const FOOTER := 3
const SLOT_KEYS: Array[String] = ["pick_slot_1", "pick_slot_2", "pick_slot_3"]

var store: SaveStore
var catalog: ItemCatalog
var content: LevelContent
var stash_capacity: int = 60
## "YYYY-MM-DDTHH:MM:SS" for the last-played rows ("" = the system clock).
var now: String = ""
## The offer seed a new game gets (0 = from the clock).
var new_game_seed: int = 0
var cue_at := Vector2.ZERO
var summaries: Array[SlotSummary] = []
## 0-2 a slot card, FOOTER the SETTINGS, LICENCES and QUIT buttons.
var slot_focus: int = 0
var button_focus: int = 0
var dialog: Dialog = Dialog.NONE
var dialog_focus: int = 1

var _dialog_slot: int = 0
## The new game waiting for an answer replaces a damaged slot.
var _forced: bool = false
var _lost_profile: Profile

@onready var _backdrop: TitleBackdrop = $Background
@onready var _cards: Array[SlotCard] = [$Cards/Slot1, $Cards/Slot2, $Cards/Slot3]
@onready var _footer: Array[Button] = [$Settings, $Licences, $Quit]
@onready var _dialog_box: Control = $Dialog
@onready var _dialog_title: Label = $Dialog/Box/Title
@onready var _dialog_text: Label = $Dialog/Box/Text
@onready var _dialog_buttons: Array[Button] = [$Dialog/Box/Confirm, $Dialog/Box/Cancel]


func _ready() -> void:
	for k: int in _cards.size():
		_cards[k].picked.connect(
			func(button: int) -> void:
				press(k, button),
		)
	for k: int in _footer.size():
		_footer[k].pressed.connect(
			func() -> void:
				press(FOOTER, k),
		)
	for k: int in _dialog_buttons.size():
		_dialog_buttons[k].pressed.connect(
			func() -> void:
				dialog_pick(k),
		)
	if store != null:
		open()


## Reads the three slots and highlights the last one played.
func open() -> void:
	var clock: String = now if not now.is_empty() else Time.get_datetime_string_from_system()
	summaries.clear()
	for slot: int in range(1, SaveStore.SLOTS + 1):
		summaries.append(SlotSummary.read(store, slot, catalog, stash_capacity, clock))
	if not is_node_ready():
		return
	for k: int in _cards.size():
		_cards[k].show_summary(summaries[k])
	slot_focus = default_slot(summaries)
	button_focus = 0
	_close_dialog()


## The slot played last, else the first empty one, else slot 1 (indices 0-2).
static func default_slot(read: Array[SlotSummary]) -> int:
	var best: int = -1
	for k: int in read.size():
		if (
			read[k].profile != null
			and (best < 0 or read[k].profile.saved_at > read[best].profile.saved_at)
		):
			best = k
	if best >= 0:
		return best
	for k: int in read.size():
		if read[k].state == SaveStore.State.EMPTY:
			return k
	return 0


## How long the picture has run, so the flight into the ship goes on from it.
func clock() -> float:
	return _backdrop.time


func card(index: int) -> SlotCard:
	return _cards[index]


func dialog_title() -> String:
	return _dialog_title.text


func dialog_text() -> String:
	return _dialog_text.text


## Presses button `button` of card `index` (or of the footer).
func press(index: int, button: int) -> void:
	_set_focus(index, button)
	if index == FOOTER:
		_cue(&"ui_select")
		var asks: Array[Signal] = [settings_requested, licences_requested, quit_requested]
		asks[button].emit()
		return
	if button >= _cards[index].button_count():
		_cue(&"kit_deny")
		return
	_cue(&"ui_select")
	match _cards[index].action_at(button):
		SlotSummary.Action.NEW_GAME:
			_ask_first_run(index, false)
		SlotSummary.Action.CONTINUE:
			_continue(index)
		SlotSummary.Action.DELETE:
			_open_dialog(Dialog.DELETE, index)
		SlotSummary.Action.NEW_GAME_HERE:
			_open_dialog(Dialog.NEW_HERE, index)


## Picks a dialog button: 0 the action, 1 cancel.
func dialog_pick(button: int) -> void:
	var which: Dialog = dialog
	var slot: int = _dialog_slot
	if which == Dialog.LOST:
		_close_dialog()
		play.emit(_lost_profile)
		return
	_cue(&"ui_select")
	_close_dialog()
	if which == Dialog.FIRST_RUN:
		_new_game(slot, _forced, button == 0)
		return
	if button != 0:
		return
	if which == Dialog.DELETE:
		SlotActions.delete(store, slot + 1)
		open()
		_set_focus(slot, 0)
	elif which == Dialog.NEW_HERE:
		_ask_first_run(slot, true)


## The first save on this PC simply starts with the lessons; with another one here
## you have most likely seen them, so it asks.
func _ask_first_run(index: int, force: bool) -> void:
	_forced = force
	for k: int in summaries.size():
		if k != index and summaries[k].profile != null:
			_open_dialog(Dialog.FIRST_RUN, index)
			return
	_new_game(index, force, true)


func _new_game(index: int, force: bool, lessons: bool) -> void:
	var seed_value: int = (
		new_game_seed
		if new_game_seed != 0
		else int(Time.get_unix_time_from_system()) % 1000000 + 1
	)
	var quests: PackedStringArray = SlotActions.starting_quests(content) if content != null else PackedStringArray()
	var profile: Profile = SlotActions.new_game(
		store,
		index + 1,
		quests,
		seed_value,
		force,
		lessons,
	)
	if profile == null:
		_cue(&"kit_deny")
		return
	play.emit(profile)


func _continue(index: int) -> void:
	var before: Profile = summaries[index].profile
	var notice: String = SlotSummary.lost_notice(before, catalog) if before.run_in_progress else ""
	var profile: Profile = SlotActions.continue_slot(store, index + 1)
	if profile == null:
		_cue(&"kit_deny")
		return
	if notice.is_empty():
		play.emit(profile)
		return
	_lost_profile = profile
	_open_dialog(Dialog.LOST, index, notice)
	_cue(&"run_lost")


func _open_dialog(which: Dialog, index: int, notice: String = "") -> void:
	dialog = which
	_dialog_slot = index
	dialog_focus = 0 if which == Dialog.LOST else 1
	_dialog_buttons[1].text = "SKIP" if which == Dialog.FIRST_RUN else "CANCEL  [Esc]"
	match which:
		Dialog.FIRST_RUN:
			_dialog_title.text = "SHOW THE FIRST RUN?"
			_dialog_text.text = "Gideon shows you round, one step at a time."
			_dialog_buttons[0].text = "SHOW ME"
		Dialog.DELETE:
			_dialog_title.text = "DELETE SLOT %d?" % (index + 1)
			_dialog_text.text = "%s\nThis can't be undone." % summaries[index].delete_text(catalog)
			_dialog_buttons[0].text = "DELETE"
		Dialog.NEW_HERE:
			_dialog_title.text = "NEW GAME IN SLOT %d?" % (index + 1)
			_dialog_text.text = "The damaged save is replaced and can't be recovered."
			_dialog_buttons[0].text = "NEW GAME"
		Dialog.LOST:
			_dialog_title.text = "LAST RUN LOST"
			_dialog_text.text = "%s\nCounted as a death." % notice
			_dialog_buttons[0].text = "CONTINUE  [Enter]"
	_dialog_box.visible = true
	_dialog_buttons[1].visible = which != Dialog.LOST
	# One button (the notice): centred; two: side by side.
	_dialog_buttons[0].position.x = 145.0 if which == Dialog.LOST else 40.0
	_paint()


func _close_dialog() -> void:
	dialog = Dialog.NONE
	_dialog_box.visible = false
	_paint()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or store == null:
		return
	if dialog != Dialog.NONE:
		_dialog_input(event)
	else:
		_slot_input(event)


func _dialog_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		if dialog == Dialog.FIRST_RUN:
			_cue(&"ui_select")
			_close_dialog()
		else:
			dialog_pick(0 if dialog == Dialog.LOST else 1)
	elif event.is_action_pressed("ui_accept"):
		dialog_pick(dialog_focus)
	elif _is_move(event):
		if dialog != Dialog.LOST:
			dialog_focus = 1 - dialog_focus
			_cue(&"ui_select")
			_paint()
	else:
		return
	get_viewport().set_input_as_handled()


func _slot_input(event: InputEvent) -> void:
	for k: int in SLOT_KEYS.size():
		if event.is_action_pressed(SLOT_KEYS[k]):
			_move_to(k, 0)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_accept"):
		press(slot_focus, button_focus)
	elif event.is_action_pressed("slot_delete") and slot_focus != FOOTER:
		var actions: Array[SlotSummary.Action] = summaries[slot_focus].actions
		var at: int = actions.find(SlotSummary.Action.DELETE)
		if at >= 0:
			press(slot_focus, at)
		else:
			_cue(&"kit_deny")
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step: int = -1 if event.is_action_pressed("ui_left") else 1
		if slot_focus == FOOTER:
			_move_to(FOOTER, clampi(button_focus + step, 0, _footer.size() - 1))
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_move_vertical(1 if event.is_action_pressed("ui_down") else -1)
	else:
		return
	get_viewport().set_input_as_handled()


## Down the buttons of a card, on to the next card, and at last the bottom row.
func _move_vertical(step: int) -> void:
	var next: int = button_focus + step
	if slot_focus != FOOTER and next >= 0 and next < _cards[slot_focus].button_count():
		_move_to(slot_focus, next)
		return
	var card_next: int = slot_focus + step
	if card_next < 0 or card_next > FOOTER:
		return
	var last: int = _cards[card_next].button_count() - 1 if step < 0 else 0
	_move_to(card_next, maxi(last, 0))


func _move_to(index: int, button: int) -> void:
	_set_focus(index, button)
	_cue(&"ui_select")


func _set_focus(index: int, button: int) -> void:
	slot_focus = index
	if index != FOOTER:
		button = clampi(button, 0, maxi(_cards[index].button_count() - 1, 0))
	button_focus = button
	_paint()


func _is_move(event: InputEvent) -> bool:
	for action: String in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		if event.is_action_pressed(action):
			return true
	return false


func _paint() -> void:
	if not is_node_ready():
		return
	for k: int in _cards.size():
		if _cards[k].summary != null:
			_cards[k].set_focus(k == slot_focus and dialog == Dialog.NONE, button_focus)
	var names: Array[String] = ["SETTINGS", "LICENCES", "QUIT"]
	for k: int in _footer.size():
		var lit: bool = slot_focus == FOOTER and button_focus == k and dialog == Dialog.NONE
		ScreenParts.paint_choice(_footer[k], names[k], lit, false)
	for k: int in _dialog_buttons.size():
		var text: String = _dialog_buttons[k].text.trim_prefix("> ")
		ScreenParts.paint_choice(
			_dialog_buttons[k],
			text,
			k == dialog_focus,
			k == 0 and dialog in [Dialog.DELETE, Dialog.NEW_HERE],
		)


func _cue(id: StringName) -> void:
	CueBus.play(id, cue_at)
