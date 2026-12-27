class_name StashTab
extends Control
## The STASH tab (Stage 5 step 6; DESIGN §9, Drafts 29 and 32): the stash
## grid and the recycler, with the pod screen's grids and controls (click
## picks, a drag picks a group, Shift+click sends one across, Ctrl+A picks
## all, Esc drops the pick, R recycles behind a confirm) and the kind
## filters. A story item can't go in the recycler while its quest is open;
## once its quest is done a spare recycles for 0 bits (D5). Each recycle
## autosaves and lets waiting claims in. Rules: PodSort over the stash.

const MESSAGE_SECONDS := 2.4
const HELP := "Point at an item to see what it is and what it is worth."

var screen: MothershipScreen
var sort: PodSort
var _filter: String = ""
var _message_left: float = 0.0
var _info_text: String = ""

@onready var _head: Label = $Left/Head
@onready var _filters: KindFilter = $Left/Filters
@onready var _grid: PodGridView = $Left/Grid
@onready var _rec_grid: PodGridView = $Right/Grid
@onready var _worth: Label = $Right/Worth
@onready var _info: ItemTicket = $Info
@onready var _receipt: Receipt = $Receipt
@onready var _recycle: ActionButton = $Recycle
@onready var _to_recycler: Button = $Buttons/ToRecycler
@onready var _clear: Button = $Buttons/Clear
@onready var _message: Label = $Message
@onready var _confirm: ConfirmBox = $Confirm


func setup(owner_screen: MothershipScreen) -> void:
	screen = owner_screen
	_grid.catalog = screen.catalog
	_rec_grid.catalog = screen.catalog
	for grid: PodGridView in [_grid, _rec_grid]:
		grid.slot_clicked.connect(_on_slot_clicked)
		grid.slots_dragged.connect(_on_dragged)
	_grid.cell_hovered.connect(_on_hovered.bind(PodSort.POD))
	_rec_grid.cell_hovered.connect(_on_hovered.bind(PodSort.RECYCLER))
	_to_recycler.pressed.connect(move_selected.bind(PodSort.POD))
	_clear.pressed.connect(clear_selection)
	$Back.pressed.connect(move_selected.bind(PodSort.RECYCLER))
	_recycle.pressed.connect(ask_recycle)
	_confirm.confirmed.connect(confirm_yes)
	_confirm.refused.connect(confirm_no)
	_filters.picked.connect(set_filter)
	for button: Node in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE
	_confirm.visible = false
	_info.show_words(HELP)
	rebuild()


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""


## A fresh sorter over the stash (after the stash changed elsewhere); drops
## the pick and empties the recycler back into the stash.
func rebuild() -> void:
	sort = PodSort.of_stash(screen.profile.stash, screen.catalog, screen.pod_def)
	sort.freed = QuestRules.freed_items(screen.profile, screen.content.quests)


func is_modal_open() -> bool:
	return _confirm.visible


func grid() -> PodGridView:
	return _grid


func recycler_grid() -> PodGridView:
	return _rec_grid


func message_text() -> String:
	return _message.text


func say(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func move_selected(from: PodSlot.Place) -> void:
	var moving: Array[PodSlot] = sort.selected_in(from)
	if from == PodSort.RECYCLER and moving.is_empty():
		moving = sort.in_place(PodSort.RECYCLER)
	if moving.is_empty():
		say("Click items in the stash first" if from == PodSort.POD else "The recycler is empty")
		return
	_moved(
		moving.size(),
		sort.move(moving, PodSort.RECYCLER if from == PodSort.POD else PodSort.POD),
	)


func clear_selection() -> void:
	sort.clear_selection()
	refresh()


func set_filter(kind: String) -> void:
	_filter = kind
	refresh()


func ask_recycle() -> void:
	var count: int = sort.in_place(PodSort.RECYCLER).size()
	if count == 0:
		say("The recycler is empty")
		screen.play(&"kit_deny")
		return
	_confirm.ask(
		"RECYCLE?",
		"Recycle %d slot%s for %d bits?\nThis can't be undone."
		% [count, "" if count == 1 else "s", sort.recycle_value()],
	)


## Recycles: the slots leave the stash, the bits go to the pool, claims move
## into the room made, and the profile is saved (one write).
func confirm_yes() -> void:
	_confirm.visible = false
	var leaving: Array[PodSlot] = sort.in_place(PodSort.RECYCLER)
	var uids: Array[int] = []
	for slot: PodSlot in leaving:
		uids.append(slot.uid)
	if not ModRules.strip(screen.profile, uids, leaving.size()):
		say("No room for the mods on those guns: free some slots first")
		screen.play(&"kit_deny")
		return
	var sold: Array[PackedStringArray] = SaleLines.rows(sort)
	var total: String = SaleLines.total(sort)
	var gained: int = sort.recycle()
	sort.remove_recycled(screen.profile.stash)
	screen.profile.bit_pool.add(gained)
	screen.play(&"pod_recycle")
	say("Recycled for %d bits" % gained)
	rebuild()
	screen.settle_claims()
	screen.changed()
	_receipt.print_sum(sold, total, "Paid. " + SaleLines.FOOT)


func confirm_no() -> void:
	_confirm.visible = false


func refresh() -> void:
	var stash: Stash = screen.profile.stash
	var shown: Array[PodSlot] = sort.in_place(PodSort.POD)
	var none: Array[int] = []
	_grid.show_slots(shown, maxi(stash.capacity, shown.size()), none, sort.selected, _faded(shown))
	var recycler: Array[PodSlot] = sort.in_place(PodSort.RECYCLER)
	var no_fade: Dictionary[int, bool] = { }
	_rec_grid.show_slots(recycler, _rec_grid.columns * _rec_grid.rows, none, sort.selected, no_fade)
	var named: String = KindFilter.name_of(_filter).to_upper()
	_head.text = named if not named.is_empty() else "STASH %d/%d" % [shown.size(), stash.capacity]
	_worth.text = "%d in" % recycler.size() if not recycler.is_empty() else "empty"
	_receipt.show_sum(SaleLines.rows(sort), SaleLines.total(sort), SaleLines.FOOT)
	if recycler.is_empty():
		_recycle.block("Nothing in it")
	else:
		_recycle.unblock()
	var picked: int = sort.selected_in(PodSort.POD).size()
	_to_recycler.visible = picked > 0
	_clear.visible = not sort.selected.is_empty()
	_to_recycler.text = "SEND %d >" % picked
	_filters.show_kind(_filter)


func _faded(shown: Array[PodSlot]) -> Dictionary[int, bool]:
	var faded: Dictionary[int, bool] = { }
	if _filter.is_empty():
		return faded
	for found: PodSlot in shown:
		if ItemLook.category(screen.catalog.item(found.item_id)) != _filter:
			faded[found.uid] = true
	return faded


func _on_slot_clicked(uid: int, shift: bool) -> void:
	if shift:
		_moved(1, sort.send(uid))
		return
	sort.toggle(uid)
	refresh()


func _on_dragged(uids: Array[int]) -> void:
	for uid: int in uids:
		sort.selected[uid] = true
	refresh()


func _moved(tried: int, refused: int) -> void:
	if refused > 0:
		say("Hand it in on COMMS first: story items can't be recycled while their quest is open")
		screen.play(&"kit_deny")
	if tried > refused:
		screen.play(&"pod_move")
	refresh()


## The hover text (BBCode) under the grids.
func info_text() -> String:
	return _info_text


func _on_hovered(index: int, place: PodSlot.Place) -> void:
	var grid_view: PodGridView = _grid if place == PodSort.POD else _rec_grid
	var uid: int = grid_view.uid_at(index)
	if uid < 0:
		_info_text = ""
		_info.show_words(HELP)
		return
	var found: PodSlot = sort.slot(uid)
	_info_text = _describe(found)
	var worth: int = -1 if sort.is_quest(found) else sort.value_of(found)
	_info.show_item(found, screen.catalog, worth, _rule(found))


## What stops an item being recycled, or makes it worth nothing.
func _rule(found: PodSlot) -> String:
	if sort.is_quest(found):
		return "Hand it in on COMMS. It can't be recycled while its quest is open."
	if screen.catalog.item(found.item_id).kind == "quest_story":
		return "Its quest is done, so it is worth nothing."
	return ""


func _describe(found: PodSlot) -> String:
	var def: ItemDef = screen.catalog.item(found.item_id)
	var head: String = "[color=#%s]%s[/color] x%d  %s %s" % [
		Rarity.color(def.tier).to_html(false),
		def.name,
		found.count,
		def.rarity,
		ItemLook.word(def),
	]
	head += "\n" + ItemText.flavour_line(def) + _effects(found)
	if sort.is_quest(found):
		return head + "\nStory item: hand it in on COMMS. It can't be recycled while its quest is open."
	if def.kind == "quest_story":
		return head + "\nIts quest is done: a spare recycles for 0 bits."
	return head + "\nRecycles for %d each (%d for this slot)" % [
		def.recycle_bits,
		sort.value_of(found),
	]


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _confirm.visible:
		if event.is_action_pressed("pod_launch") or event.is_action_pressed("pod_recycle"):
			confirm_yes()
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			confirm_no()
		else:
			return
	elif event.is_action_pressed("pod_recycle"):
		ask_recycle()
	elif event.is_action_pressed("pod_select_all"):
		sort.select_all(PodSort.POD)
		refresh()
	elif event.is_action_pressed("ui_cancel") and not sort.selected.is_empty():
		clear_selection()
	else:
		return
	get_viewport().set_input_as_handled()


func _effects(found: PodSlot) -> String:
	return GearText.hover_line(found, screen.catalog) + ModText.hover_line(found, screen.catalog)
